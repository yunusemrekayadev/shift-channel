import { createHash, timingSafeEqual } from 'node:crypto';

export const channels = ['operations', 'maintenance', 'dispatch'];
export const pageSize = 24;
export const windowDays = 7;
export const channelOk = (channel) => channels.includes(channel);
export const bucketOk = (bucket) => typeof bucket === 'string' && /^\d{8}$/.test(bucket);
export const keyOk = (key) => typeof key === 'string' && /^[0-9a-f]{64}$/.test(key);
const hash = (value) => createHash('sha256').update(value).digest();

export class Problem extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
    this.code = code;
  }
}

export function buckets(now = Date.now()) {
  return Array.from({ length: windowDays }, (_, day) =>
    new Date(now - day * 86400000).toISOString().slice(0,10).replaceAll('-',''));
}

export function members(config) {
  const people = config?.split(',').map((item) => item.split(':')) ?? [];
  if (people.length < 1 || people.length > 30 || people.some(([name, key, extra]) =>
    !/^[a-z][a-z0-9-]{1,23}$/.test(name) || !keyOk(key) || extra !== undefined) ||
    new Set(people.map(([name]) => name)).size !== people.length ||
    new Set(people.map(([,key]) => key)).size !== people.length) {
    throw new Error('SHIFT_MEMBERS must contain unique member names and 64-digit lowercase hex keys.');
  }
  const credentials = people.map(([name, key]) => [name, hash(`Bearer ${key}`)]);
  return (header) => {
    if (typeof header !== 'string') throw new Problem(401, 'unauthorized');
    const candidate = hash(header);
    let result;
    for (const [name, expected] of credentials) {
      if (timingSafeEqual(candidate, expected)) result = name;
    }
    if (!result) throw new Problem(401, 'unauthorized');
    return result;
  };
}

export function sendInput(value, now = Date.now()) {
  const { id, channel, body } = value ?? {};
  if (typeof id !== 'string' || !/^\d{8}-[0-9a-f]{32}$/.test(id) ||
      !channelOk(channel) || typeof body !== 'string') throw new Problem(400,'invalid');
  const bucket = id.slice(0,8);
  if (!buckets(now).includes(bucket)) throw new Problem(422,'expired');
  const clean = body.trim().normalize('NFC').replace(/\r\n?/g,'\n');
  if (clean.length < 1 || clean.length > 600 || /[\p{Cc}\p{Cf}]/u.test(clean.replaceAll('\n',''))) {
    throw new Problem(400,'invalid');
  }
  return { id, channel, bucket, body: clean };
}

export function changeInput(value, now = Date.now()) {
  if (!channelOk(value?.channel) || value.after == null || typeof value.after !== 'object' ||
      Array.isArray(value.after)) throw new Problem(400,'invalid');
  const entries = Object.entries(value.after);
  if (entries.length > windowDays || entries.some(([day,seq]) =>
    !bucketOk(day) || !Number.isSafeInteger(seq) || seq < 0 || seq > 2147483647)) {
    throw new Problem(400,'invalid');
  }
  const after = Object.fromEntries(entries);
  return { channel: value.channel, partitionStarts: buckets(now).map((day) => [day, after[day] ?? 0]) };
}
