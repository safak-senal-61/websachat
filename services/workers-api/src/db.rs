//! Neon HTTP query execution (the only network-bound part of the DB layer).

use worker::{Fetch, Headers, Method, Request, RequestInit};

use crate::neon::{
    DbError, NeonTarget, Param, Row, batch_request_body, parse_batch_response, parse_response,
    request_body,
};

pub struct Db {
    target: NeonTarget,
}

impl Db {
    pub fn new(target: NeonTarget) -> Self {
        Self { target }
    }

    pub async fn query(&self, sql: &str, params: &[Param]) -> Result<Vec<Row>, DbError> {
        let headers = Headers::new();
        let set = |name: &str, value: &str| {
            headers
                .set(name, value)
                .map_err(|e| DbError::Transport(e.to_string()))
        };
        set("Content-Type", "application/json")?;
        set("Neon-Connection-String", &self.target.connection_string)?;
        // Text output keeps parsing uniform and avoids lossy int8/timestamptz conversion.
        set("Neon-Raw-Text-Output", "true")?;
        set("Neon-Array-Mode", "false")?;

        let mut init = RequestInit::new();
        init.with_method(Method::Post)
            .with_headers(headers)
            .with_body(Some(request_body(sql, params).into()));
        let request = Request::new_with_init(&self.target.endpoint, &init)
            .map_err(|e| DbError::Transport(e.to_string()))?;

        let mut response = Fetch::Request(request)
            .send()
            .await
            .map_err(|e| DbError::Transport(e.to_string()))?;
        let status = response.status_code();
        let body = response
            .text()
            .await
            .map_err(|e| DbError::Transport(e.to_string()))?;
        parse_response(status, &body)
    }

    /// Applies several statements in one Neon HTTP transaction. Migration
    /// setup uses this to stay within the Worker's outbound request budget.
    pub async fn batch(&self, statements: &[String]) -> Result<(), DbError> {
        let headers = Headers::new();
        let set = |name: &str, value: &str| {
            headers
                .set(name, value)
                .map_err(|e| DbError::Transport(e.to_string()))
        };
        set("Content-Type", "application/json")?;
        set("Neon-Connection-String", &self.target.connection_string)?;
        set("Neon-Raw-Text-Output", "true")?;
        set("Neon-Array-Mode", "false")?;

        let mut init = RequestInit::new();
        init.with_method(Method::Post)
            .with_headers(headers)
            .with_body(Some(batch_request_body(statements).into()));
        let request = Request::new_with_init(&self.target.endpoint, &init)
            .map_err(|e| DbError::Transport(e.to_string()))?;

        let mut response = Fetch::Request(request)
            .send()
            .await
            .map_err(|e| DbError::Transport(e.to_string()))?;
        let status = response.status_code();
        let body = response
            .text()
            .await
            .map_err(|e| DbError::Transport(e.to_string()))?;
        parse_batch_response(status, &body)
    }

    pub async fn query_one(&self, sql: &str, params: &[Param]) -> Result<Row, DbError> {
        self.query(sql, params)
            .await?
            .into_iter()
            .next()
            .ok_or_else(|| DbError::Protocol("query returned no rows".to_string()))
    }

    pub async fn query_opt(&self, sql: &str, params: &[Param]) -> Result<Option<Row>, DbError> {
        Ok(self.query(sql, params).await?.into_iter().next())
    }

    pub async fn exists(&self, sql: &str, params: &[Param]) -> Result<bool, DbError> {
        self.query_one(sql, params).await?.bool("exists")
    }
}
