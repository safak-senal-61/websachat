//! Call provider selection. Two providers share the load so that neither
//! exceeds its free monthly allowance (10,000 participant-minutes each).

use serde::{Deserialize, Serialize};

/// Hard cap on one session when no explicit "end" arrives.
pub const MAX_SESSION_MINUTES: i64 = 240;
/// Seconds that issued call tokens stay valid.
pub const TOKEN_TTL_SECONDS: u32 = (MAX_SESSION_MINUTES as u32) * 60;
/// Default monthly limit per provider: 90% of the 10,000 free minutes.
pub const DEFAULT_MONTHLY_LIMIT_MINUTES: i64 = 9_000;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Provider {
    Agora,
    #[serde(rename = "realtimekit")]
    RealtimeKit,
}

impl Provider {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Agora => "agora",
            Self::RealtimeKit => "realtimekit",
        }
    }

    pub fn parse(value: &str) -> Option<Self> {
        match value.trim().to_ascii_lowercase().as_str() {
            "agora" => Some(Self::Agora),
            "realtimekit" => Some(Self::RealtimeKit),
            _ => None,
        }
    }

    pub fn other(self) -> Self {
        match self {
            Self::Agora => Self::RealtimeKit,
            Self::RealtimeKit => Self::Agora,
        }
    }
}

/// Minutes used and whether the provider is configured, per provider.
#[derive(Debug, Clone, Copy)]
pub struct Usage {
    pub used_minutes: i64,
    pub configured: bool,
}

impl Usage {
    fn has_room(&self, limit: i64) -> bool {
        self.configured && self.used_minutes < limit
    }
}

/// Picks the provider for a new channel: the primary until its limit is
/// reached, then the other. `None` means both are exhausted or unconfigured.
pub fn choose_provider(
    primary: Provider,
    agora: Usage,
    realtimekit: Usage,
    limit: i64,
) -> Option<Provider> {
    let usage = |provider: Provider| match provider {
        Provider::Agora => agora,
        Provider::RealtimeKit => realtimekit,
    };
    [primary, primary.other()]
        .into_iter()
        .find(|provider| usage(*provider).has_room(limit))
}

/// Whole minutes between start and end (rounded up), capped.
pub fn billed_minutes(started_ms: i64, ended_ms: i64) -> i64 {
    let seconds = ((ended_ms - started_ms) / 1000).max(0);
    ((seconds + 59) / 60).clamp(1, MAX_SESSION_MINUTES)
}

/// Channel names are server-generated UUIDs; this guards user-supplied ids.
pub fn is_valid_channel(value: &str) -> bool {
    uuid::Uuid::parse_str(value).is_ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn usage(used: i64, configured: bool) -> Usage {
        Usage {
            used_minutes: used,
            configured,
        }
    }

    #[test]
    fn primary_is_used_until_limit_then_fallback() {
        let limit = 9_000;
        assert_eq!(
            choose_provider(
                Provider::RealtimeKit,
                usage(0, true),
                usage(100, true),
                limit
            ),
            Some(Provider::RealtimeKit)
        );
        assert_eq!(
            choose_provider(
                Provider::RealtimeKit,
                usage(0, true),
                usage(9_000, true),
                limit
            ),
            Some(Provider::Agora)
        );
        assert_eq!(
            choose_provider(
                Provider::Agora,
                usage(9_500, true),
                usage(8_999, true),
                limit
            ),
            Some(Provider::RealtimeKit)
        );
    }

    #[test]
    fn exhausted_or_unconfigured_providers_are_skipped() {
        let limit = 9_000;
        assert_eq!(
            choose_provider(
                Provider::Agora,
                usage(9_000, true),
                usage(9_000, true),
                limit
            ),
            None
        );
        assert_eq!(
            choose_provider(Provider::Agora, usage(0, false), usage(0, true), limit),
            Some(Provider::RealtimeKit)
        );
        assert_eq!(
            choose_provider(Provider::Agora, usage(0, false), usage(0, false), limit),
            None
        );
    }

    #[test]
    fn minutes_round_up_and_cap() {
        assert_eq!(billed_minutes(0, 1_000), 1);
        assert_eq!(billed_minutes(0, 60_000), 1);
        assert_eq!(billed_minutes(0, 61_000), 2);
        assert_eq!(billed_minutes(0, 99_999_999_999), MAX_SESSION_MINUTES);
        assert_eq!(billed_minutes(5_000, 1_000), 1);
    }

    #[test]
    fn provider_names_round_trip() {
        for provider in [Provider::Agora, Provider::RealtimeKit] {
            assert_eq!(Provider::parse(provider.as_str()), Some(provider));
        }
        assert_eq!(Provider::parse("zoom"), None);
    }
}
