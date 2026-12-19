//! Per-user realtime hub (Durable Object, SQLite-backed so it runs on the
//! Workers Free plan). One instance per user id. Each device keeps one
//! WebSocket to its user's hub; messages to another user are relayed to that
//! user's hub. Uses the WebSocket Hibernation API, so idle connections do not
//! consume duration.
//!
//! Client frames (JSON text):
//!   {"type":"ping"}                                  -> {"type":"pong"}
//!   {"type":"send","to":"<uuid>","payload":{...}}   -> relayed as
//!        {"type":"message","from":"<uuid>","payload":{...}}
//!      or {"type":"undelivered","to":"<uuid>"} when the recipient is offline
//!   {"type":"broadcast","users":["<uuid>",...],"payload":{...}} -> relayed to all online targets
//!   {"type":"presence","users":["<uuid>", ...]}     -> {"type":"presence","online":{"<uuid>":bool}}
//!
//! Audio/video never use this channel; use `/v1/calls`.

use std::cell::Cell;

use serde::Deserialize;
use serde_json::{Value, json};
use uuid::Uuid;
use worker::{
    DurableObject, Env, Headers, Method, Request, RequestInit, Response, Result, State, WebSocket,
    WebSocketIncomingMessage, WebSocketPair, durable_object,
};

use crate::platform::now_ms;

const MAX_FRAME_BYTES: usize = 16 * 1024;
const MAX_PRESENCE_USERS: usize = 20;
const MAX_BROADCAST_USERS: usize = 30;
const MAX_SOCKETS_PER_USER: usize = 5;
const WINDOW_MS: i64 = 10_000;
const MAX_FRAMES_PER_WINDOW: u32 = 40;

#[derive(Deserialize)]
#[serde(tag = "type", rename_all = "lowercase")]
enum Frame {
    Ping,
    Send { to: Uuid, payload: Value },
    Broadcast { users: Vec<Uuid>, payload: Value },
    Presence { users: Vec<Uuid> },
}

#[durable_object]
pub struct UserHub {
    state: State,
    env: Env,
    window_start: Cell<i64>,
    window_count: Cell<u32>,
}

impl DurableObject for UserHub {
    fn new(state: State, env: Env) -> Self {
        Self {
            state,
            env,
            window_start: Cell::new(0),
            window_count: Cell::new(0),
        }
    }

    async fn fetch(&self, req: Request) -> Result<Response> {
        let path = req.path();
        match path.as_str() {
            "/connect" => self.accept(&req),
            "/deliver" => self.deliver(req).await,
            "/presence" => Response::from_json(&json!({
                "online": !self.state.get_websockets().is_empty()
            })),
            _ => Response::error("Not found", 404),
        }
    }

    async fn websocket_message(
        &self,
        ws: WebSocket,
        message: WebSocketIncomingMessage,
    ) -> Result<()> {
        let WebSocketIncomingMessage::String(text) = message else {
            return reply(&ws, json!({"type":"error","code":"binary_not_supported"}));
        };
        if text.len() > MAX_FRAME_BYTES {
            return reply(&ws, json!({"type":"error","code":"frame_too_large"}));
        }
        if !self.allow_frame() {
            return reply(&ws, json!({"type":"error","code":"rate_limited"}));
        }
        let Ok(frame) = serde_json::from_str::<Frame>(&text) else {
            return reply(&ws, json!({"type":"error","code":"invalid_frame"}));
        };
        let Ok(Some(from)) = ws.deserialize_attachment::<String>() else {
            return ws.close(Some(1011), Some("missing identity"));
        };

        match frame {
            Frame::Ping => reply(&ws, json!({"type":"pong"})),
            Frame::Send { to, payload } => {
                let delivered = self.relay(&from, to, payload).await.unwrap_or(false);
                if delivered {
                    Ok(())
                } else {
                    reply(&ws, json!({"type":"undelivered","to":to}))
                }
            }
            Frame::Broadcast { users, payload } => {
                for user in users.into_iter().take(MAX_BROADCAST_USERS) {
                    let _ = self.relay(&from, user, payload.clone()).await;
                }
                Ok(())
            }
            Frame::Presence { users } => {
                let mut online = serde_json::Map::new();
                for user in users.into_iter().take(MAX_PRESENCE_USERS) {
                    let is_online = self.is_online(user).await.unwrap_or(false);
                    online.insert(user.to_string(), Value::Bool(is_online));
                }
                reply(&ws, json!({"type":"presence","online":online}))
            }
        }
    }

    async fn websocket_close(
        &self,
        ws: WebSocket,
        code: usize,
        _reason: String,
        _was_clean: bool,
    ) -> Result<()> {
        // Close codes 1005/1006 cannot be echoed back.
        let code = if (1000..5000).contains(&code) && code != 1005 && code != 1006 {
            Some(code as u16)
        } else {
            Some(1000)
        };
        let _ = ws.close(code, Some("closing"));
        Ok(())
    }

    async fn websocket_error(&self, ws: WebSocket, _error: worker::Error) -> Result<()> {
        let _ = ws.close(Some(1011), Some("error"));
        Ok(())
    }
}

impl UserHub {
    fn accept(&self, req: &Request) -> Result<Response> {
        let Some(user) = req.headers().get("x-user-id")? else {
            return Response::error("Unauthorized", 401);
        };
        if self.state.get_websockets().len() >= MAX_SOCKETS_PER_USER {
            return Response::error("Too many connections", 429);
        }
        let pair = WebSocketPair::new()?;
        pair.server.serialize_attachment(user)?;
        self.state.accept_web_socket(&pair.server);
        Response::from_websocket(pair.client)
    }

    async fn deliver(&self, mut req: Request) -> Result<Response> {
        let sockets = self.state.get_websockets();
        if sockets.is_empty() {
            return Response::error("offline", 404);
        }
        let body: Value = req.json().await?;
        let text = body.to_string();
        for socket in sockets {
            let _ = socket.send_with_str(&text);
        }
        Response::ok("delivered")
    }

    fn allow_frame(&self) -> bool {
        let now = now_ms();
        if now - self.window_start.get() > WINDOW_MS {
            self.window_start.set(now);
            self.window_count.set(0);
        }
        self.window_count.set(self.window_count.get() + 1);
        self.window_count.get() <= MAX_FRAMES_PER_WINDOW
    }

    fn peer(&self, user: Uuid) -> Result<worker::Stub> {
        self.env
            .durable_object("USER_HUB")?
            .id_from_name(&user.to_string())?
            .get_stub()
    }

    async fn relay(&self, from: &str, to: Uuid, payload: Value) -> Result<bool> {
        let body = json!({"type":"message","from":from,"payload":payload}).to_string();
        let headers = Headers::new();
        headers.set("Content-Type", "application/json")?;
        let mut init = RequestInit::new();
        init.with_method(Method::Post)
            .with_headers(headers)
            .with_body(Some(body.into()));
        let request = Request::new_with_init("https://hub/deliver", &init)?;
        let response = self.peer(to)?.fetch_with_request(request).await?;
        Ok(response.status_code() == 200)
    }

    async fn is_online(&self, user: Uuid) -> Result<bool> {
        let request = Request::new("https://hub/presence", Method::Get)?;
        let mut response = self.peer(user)?.fetch_with_request(request).await?;
        let value: Value = response.json().await?;
        Ok(value["online"].as_bool().unwrap_or(false))
    }
}

fn reply(ws: &WebSocket, value: Value) -> Result<()> {
    ws.send_with_str(value.to_string())
}
