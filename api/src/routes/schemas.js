'use strict';
const { z } = require('zod');

// Every input the API accepts, checked at the edge. `.strict()` refuses unknown fields instead of ignoring them.
const phone = z.string().trim().regex(/^[4569]\d{7}$/, 'a Kuwaiti mobile number of 8 digits');
const password = z.string().min(8).max(200);
const name = z.string().trim().min(2).max(60);
const area = z.string().trim().min(2).max(40);
// Kuwait and a margin around it: a point far outside is a mistake, not a place in the country.
const lat = z.number().min(28).max(31);
const lng = z.number().min(46).max(49.5);
const id = z.coerce.number().int().positive().max(2147483647);

const register = z.object({
  name,
  phone,
  password,
  role: z.enum(['citizen', 'beekeeper']),
  area,
  lat: lat.optional(),
  lng: lng.optional(),
  yearsExperience: z.number().int().min(0).max(80).optional(),
}).strict();

const login = z.object({ phone, password: z.string().min(1).max(200) }).strict();
const refresh = z.object({ refreshToken: z.string().min(20).max(200) }).strict();

const updateMe = z.object({
  name: name.optional(),
  area: area.optional(),
  lat: lat.optional(),
  lng: lng.optional(),
  available: z.boolean().optional(),
  yearsExperience: z.number().int().min(0).max(80).optional(),
}).strict();

const deleteMe = z.object({ password: z.string().min(1).max(200) }).strict();

const common = {
  place: z.string().trim().min(1).max(40),
  area,
  address: z.string().trim().max(200).default(''),
  lat: lat.optional(),
  lng: lng.optional(),
  phone,
  notes: z.string().trim().max(500).default(''),
};

const rescue = z.object({
  type: z.literal('rescue'),
  ...common,
  size: z.enum(['small', 'medium', 'large']),
  urgent: z.boolean().default(false),
}).strict();

const apiary = z.object({
  type: z.literal('apiary'),
  ...common,
  hives: z.number().int().min(1).max(50),
  spaceM2: z.number().int().min(1).max(10000),
  shade: z.boolean(),
  water: z.boolean(),
  farFromSpray: z.boolean(),
  purposes: z.array(z.enum(['honey', 'pollination', 'education', 'environment'])).max(4).default([]),
}).strict();

const newRequest = z.discriminatedUnion('type', [rescue, apiary]).transform((r) => ({
  type: r.type,
  place: r.place,
  size: r.type === 'rescue' ? r.size : null,
  area: r.area,
  address: r.address,
  lat: r.lat ?? null,
  lng: r.lng ?? null,
  phone: r.phone,
  notes: r.notes,
  urgent: r.type === 'rescue' ? r.urgent : false,
  hives: r.type === 'apiary' ? r.hives : null,
  spaceM2: r.type === 'apiary' ? r.spaceM2 : null,
  shade: r.type === 'apiary' ? r.shade : null,
  water: r.type === 'apiary' ? r.water : null,
  farFromSpray: r.type === 'apiary' ? r.farFromSpray : null,
  purposes: r.type === 'apiary' ? r.purposes.join(',') : null,
}));

const newAlert = z.object({
  area,
  location: z.string().trim().max(160).default(''),
  lat: lat.optional(),
  lng: lng.optional(),
  sprayDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  sprayTime: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/),
  pesticide: z.enum(['insecticide', 'mosquito_fog', 'fungicide', 'herbicide']),
  source: z.enum(['farm', 'municipality', 'company', 'other']),
  radiusKm: z.number().min(0.5).max(20),
}).strict().transform((a) => ({ ...a, lat: a.lat ?? null, lng: a.lng ?? null }));

const categories = ['sustainability', 'experience', 'research', 'question'];
const newPost = z.object({
  category: z.enum(categories),
  title: z.string().trim().min(3).max(140),
  body: z.string().trim().max(3000).default(''),
  metric: z.string().trim().max(80).optional(),
  before: z.string().trim().max(30).optional(),
  after: z.string().trim().max(30).optional(),
}).strict().transform((p) => ({
  ...p,
  metric: p.metric || null,
  before: p.metric ? p.before || null : null,
  after: p.metric ? p.after || null : null,
}));

const postPage = z.object({
  category: z.enum(categories).optional(),
  limit: z.coerce.number().int().min(1).max(50).default(30),
  before: z.coerce.number().int().min(0).max(2147483647).default(0),
}).strict();

const newComment = z.object({ text: z.string().trim().min(1).max(1000) }).strict();

const survey = z.object({
  phase: z.enum(['before', 'after']),
  answers: z.array(z.number().int().min(0).max(9)).length(5),
}).strict();

const adminLogin = z.object({ username: z.string().trim().min(3).max(40), password: z.string().min(1).max(200) }).strict();
const adminPassword = z.object({ current: z.string().max(200).optional(), next: z.string().min(6).max(200) }).strict();
const keeperStatus = z.object({ status: z.enum(['pending', 'approved', 'rejected']).default('pending') }).strict();

module.exports = {
  id, register, login, refresh, updateMe, deleteMe, newRequest, newAlert, newPost, postPage, newComment, survey,
  adminLogin, adminPassword, keeperStatus,
};
