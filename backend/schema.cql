CREATE TABLE IF NOT EXISTS timeline (
  channel text,
  bucket text,
  position text,
  head int static,
  sequence int,
  message_id text,
  author text,
  body text,
  accepted_at timestamp,
  PRIMARY KEY ((channel, bucket), position)
) WITH default_time_to_live = 2592000;
