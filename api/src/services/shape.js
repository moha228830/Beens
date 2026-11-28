'use strict';
const { distanceKm } = require('../geo');

// Rows become the JSON the app reads (camelCase), and nothing more than the caller may see.
const bool = (v) => v === true || v === 1 || v === 't' || v === 'true' || v === '1';
const num = (v) => (v == null ? null : Number(v));
const iso = (v) => (v == null ? null : new Date(v).toISOString());
const day = (v) => {
  if (v == null) return null;
  if (v instanceof Date) {
    const y = v.getFullYear();
    const m = String(v.getMonth() + 1).padStart(2, '0');
    const d = String(v.getDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
  }
  return String(v).slice(0, 10);
};

function user(u) {
  return {
    id: u.id,
    phone: u.phone,
    name: u.name,
    role: u.role,
    keeperStatus: u.keeper_status,
    area: u.area,
    lat: num(u.lat),
    lng: num(u.lng),
    available: bool(u.available),
    yearsExperience: num(u.years_experience) || 0,
    createdAt: iso(u.created_at),
  };
}

// What a request shows depends on who looks: the owner and the keeper who took it see the phone and the address; a keeper
// deciding whether to take a waiting request sees the area, the place and the distance, not the person's details.
function request(r, viewer) {
  const isOwner = viewer && viewer.id === r.user_id;
  const isKeeper = viewer && r.keeper_id != null && viewer.id === r.keeper_id;
  const full = isOwner || isKeeper;
  return {
    id: r.id,
    type: r.type,
    status: r.status,
    place: r.place,
    size: r.size,
    area: r.area,
    address: full ? r.address : null,
    lat: num(r.lat),
    lng: num(r.lng),
    phone: full ? r.phone : null,
    notes: r.notes,
    urgent: bool(r.urgent),
    hives: num(r.hives),
    spaceM2: num(r.space_m2),
    shade: r.shade == null ? null : bool(r.shade),
    water: r.water == null ? null : bool(r.water),
    farFromSpray: r.far_from_spray == null ? null : bool(r.far_from_spray),
    purposes: r.purposes,
    createdAt: iso(r.created_at),
    updatedAt: iso(r.updated_at),
    ownerName: r.owner_name,
    isMine: !!isOwner,
    assignedToMe: !!isKeeper,
    keeper: r.keeper_id != null && r.keeper_name
      ? {
          id: r.keeper_id,
          name: r.keeper_name,
          phone: isOwner && r.status !== 'cancelled' ? r.keeper_phone : null,
          yearsExperience: num(r.keeper_years) || 0,
        }
      : null,
    distanceKm: viewer ? distanceKm(viewer, { lat: num(r.lat), lng: num(r.lng) }) : null,
  };
}

function alert(a, viewer) {
  return {
    id: a.id,
    area: a.area,
    location: a.location,
    lat: num(a.lat),
    lng: num(a.lng),
    sprayDate: day(a.spray_date),
    sprayTime: a.spray_time,
    pesticide: a.pesticide,
    source: a.source,
    level: a.level,
    radiusKm: num(a.radius_km),
    createdAt: iso(a.created_at),
    protections: num(a.protections) || 0,
    protected: bool(a.protected),
    reportedByMe: !!viewer && viewer.id === a.user_id,
    distanceKm: viewer ? distanceKm(viewer, { lat: num(a.lat), lng: num(a.lng) }) : null,
  };
}

function post(p, viewerId) {
  return {
    id: p.id,
    category: p.category,
    title: p.title,
    body: p.body,
    metric: p.metric,
    before: p.before_value,
    after: p.after_value,
    createdAt: iso(p.created_at),
    author: { id: p.user_id, name: p.author, area: p.author_area, verifiedKeeper: p.author_role === 'beekeeper' && p.author_status === 'approved' },
    likes: num(p.likes) || 0,
    tries: num(p.tries) || 0,
    comments: num(p.comments) || 0,
    liked: bool(p.liked),
    tried: bool(p.tried),
    isMine: p.user_id === viewerId,
  };
}

function comment(c) {
  return {
    id: c.id,
    text: c.text,
    createdAt: iso(c.created_at),
    author: { id: c.user_id, name: c.author, verifiedKeeper: c.author_role === 'beekeeper' && c.author_status === 'approved' },
  };
}

function notification(n) {
  return { id: n.id, kind: n.kind, title: n.title, body: n.body, refId: num(n.ref_id), read: bool(n.is_read), createdAt: iso(n.created_at) };
}

module.exports = { bool, num, iso, day, user, request, alert, post, comment, notification };
