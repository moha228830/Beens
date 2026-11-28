-- نحّال الكويت: the first schema. Forward-only: to change a table, add 002_... (never edit this file once applied).

CREATE TABLE users (
  id               integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  phone            text        NOT NULL UNIQUE CHECK (length(phone) = 8),
  name             text        NOT NULL CHECK (length(name) BETWEEN 2 AND 60),
  password_hash    text        NOT NULL,
  role             text        NOT NULL DEFAULT 'citizen' CHECK (role IN ('citizen', 'beekeeper')),
  keeper_status    text        NOT NULL DEFAULT 'none' CHECK (keeper_status IN ('none', 'pending', 'approved', 'rejected')),
  area             text        NOT NULL CHECK (length(area) BETWEEN 2 AND 40),
  lat              double precision,
  lng              double precision,
  available        boolean     NOT NULL DEFAULT true,
  years_experience integer     NOT NULL DEFAULT 0 CHECK (years_experience BETWEEN 0 AND 80),
  created_at       timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX users_keepers ON users (role, keeper_status);

CREATE TABLE admins (
  id            integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  username      text        NOT NULL UNIQUE CHECK (length(username) BETWEEN 3 AND 40),
  password_hash text        NOT NULL,
  must_change   boolean     NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE refresh_tokens (
  id         integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id    integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  token_hash text        NOT NULL UNIQUE,
  expires_at timestamptz NOT NULL,
  revoked    boolean     NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX refresh_tokens_user ON refresh_tokens (user_id);

CREATE TABLE requests (
  id             integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id        integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  type           text        NOT NULL CHECK (type IN ('rescue', 'apiary')),
  status         text        NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'on_the_way', 'done', 'cancelled')),
  keeper_id      integer     REFERENCES users (id) ON DELETE SET NULL,
  place          text        NOT NULL CHECK (length(place) BETWEEN 1 AND 40),
  size           text        CHECK (length(size) <= 40),
  area           text        NOT NULL CHECK (length(area) BETWEEN 2 AND 40),
  address        text        NOT NULL DEFAULT '' CHECK (length(address) <= 200),
  lat            double precision,
  lng            double precision,
  phone          text        NOT NULL CHECK (length(phone) = 8),
  notes          text        NOT NULL DEFAULT '' CHECK (length(notes) <= 500),
  urgent         boolean     NOT NULL DEFAULT false,
  hives          integer     CHECK (hives BETWEEN 1 AND 50),
  space_m2       integer     CHECK (space_m2 BETWEEN 1 AND 10000),
  shade          boolean,
  water          boolean,
  far_from_spray boolean,
  purposes       text        CHECK (length(purposes) <= 200),
  created_at     timestamptz NOT NULL DEFAULT now(),
  updated_at     timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX requests_user ON requests (user_id, id);
CREATE INDEX requests_keeper ON requests (keeper_id, id);
CREATE INDEX requests_status ON requests (status, id);

CREATE TABLE request_declines (
  request_id integer NOT NULL REFERENCES requests (id) ON DELETE CASCADE,
  keeper_id  integer NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  PRIMARY KEY (request_id, keeper_id)
);

CREATE TABLE alerts (
  id         integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id    integer     REFERENCES users (id) ON DELETE SET NULL,
  area       text        NOT NULL CHECK (length(area) BETWEEN 2 AND 40),
  location   text        NOT NULL DEFAULT '' CHECK (length(location) <= 160),
  lat        double precision,
  lng        double precision,
  spray_date date        NOT NULL,
  spray_time text        NOT NULL CHECK (length(spray_time) = 5),
  pesticide  text        NOT NULL CHECK (length(pesticide) BETWEEN 2 AND 40),
  source     text        NOT NULL CHECK (length(source) BETWEEN 2 AND 40),
  level      text        NOT NULL CHECK (level IN ('high', 'medium', 'low')),
  radius_km  double precision NOT NULL CHECK (radius_km > 0 AND radius_km <= 20),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX alerts_date ON alerts (spray_date, id);

CREATE TABLE alert_protections (
  alert_id   integer     NOT NULL REFERENCES alerts (id) ON DELETE CASCADE,
  user_id    integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (alert_id, user_id)
);

CREATE TABLE posts (
  id           integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id      integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  category     text        NOT NULL CHECK (category IN ('sustainability', 'experience', 'research', 'question')),
  title        text        NOT NULL CHECK (length(title) BETWEEN 3 AND 140),
  body         text        NOT NULL CHECK (length(body) <= 3000),
  metric       text        CHECK (length(metric) <= 80),
  before_value text        CHECK (length(before_value) <= 30),
  after_value  text        CHECK (length(after_value) <= 30),
  created_at   timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX posts_category ON posts (category, id);

CREATE TABLE post_likes (
  post_id integer NOT NULL REFERENCES posts (id) ON DELETE CASCADE,
  user_id integer NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  PRIMARY KEY (post_id, user_id)
);

CREATE TABLE post_tries (
  post_id    integer     NOT NULL REFERENCES posts (id) ON DELETE CASCADE,
  user_id    integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (post_id, user_id)
);

CREATE TABLE comments (
  id         integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  post_id    integer     NOT NULL REFERENCES posts (id) ON DELETE CASCADE,
  user_id    integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  text       text        NOT NULL CHECK (length(text) BETWEEN 1 AND 1000),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX comments_post ON comments (post_id, id);

CREATE TABLE notifications (
  id         integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id    integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  kind       text        NOT NULL CHECK (length(kind) <= 30),
  title      text        NOT NULL CHECK (length(title) <= 120),
  body       text        NOT NULL CHECK (length(body) <= 300),
  ref_id     integer,
  is_read    boolean     NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX notifications_user ON notifications (user_id, id);

CREATE TABLE surveys (
  id         integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id    integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  phase      text        NOT NULL CHECK (phase IN ('before', 'after')),
  answers    text        NOT NULL CHECK (length(answers) <= 200),
  q1         integer     NOT NULL CHECK (q1 BETWEEN 0 AND 9),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, phase)
);
