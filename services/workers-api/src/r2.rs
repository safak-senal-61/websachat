//! R2 access for the Workers API.
//!
//! * Upload/download use presigned S3 URLs, so file bytes never pass through
//!   the Worker (no CPU/memory cost, no proxying of large files).
//! * `head`/`delete` use the native R2 binding, which needs no signing at all.

use std::time::Duration;

use worker::Bucket;

use websachat_core::r2sign::R2Signer;

use crate::platform::now_utc;

pub struct Media {
    pub bucket: Bucket,
    pub signer: R2Signer,
}

pub struct ObjectMeta {
    pub size: u64,
    pub content_type: Option<String>,
}

impl Media {
    pub fn presigned_put(
        &self,
        key: &str,
        content_type: &str,
        content_length: u64,
        expires: Duration,
    ) -> String {
        self.signer
            .presigned_put(key, content_type, content_length, expires, now_utc())
    }

    pub fn presigned_get(&self, key: &str, expires: Duration) -> String {
        self.signer.presigned_get(key, expires, now_utc())
    }

    pub async fn head(&self, key: &str) -> worker::Result<Option<ObjectMeta>> {
        Ok(self.bucket.head(key).await?.map(|object| ObjectMeta {
            size: object.size(),
            content_type: object
                .http_metadata()
                .content_type
                .map(|value| value.to_ascii_lowercase()),
        }))
    }

    pub async fn delete(&self, key: &str) -> worker::Result<()> {
        self.bucket.delete(key).await
    }
}
