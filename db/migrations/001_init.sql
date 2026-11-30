-- نحّال الكويت: the first schema. Forward-only: to change a table, add 002_... and never edit this file once it is applied.

-- People who use the app: a citizen asks for help with bees, a beekeeper answers requests.
CREATE TABLE users (
  id            integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  email         text        NOT NULL UNIQUE CHECK (length(email) <= 254),
  password_hash text        NOT NULL,
  name          text        NOT NULL CHECK (length(name) BETWEEN 2 AND 80),
  phone         text        NOT NULL DEFAULT '' CHECK (length(phone) <= 20),
  area          text        NOT NULL DEFAULT '' CHECK (length(area) <= 60),
  role          text        NOT NULL DEFAULT 'citizen' CHECK (role IN ('citizen', 'beekeeper')),
  verified      boolean     NOT NULL DEFAULT false,  -- a beekeeper the administration has checked
  disabled      boolean     NOT NULL DEFAULT false,
  years         integer     NOT NULL DEFAULT 0 CHECK (years BETWEEN 0 AND 80),
  rescues       integer     NOT NULL DEFAULT 0 CHECK (rescues >= 0),
  rating        numeric(2,1) NOT NULL DEFAULT 5.0 CHECK (rating BETWEEN 0 AND 5),
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX users_role ON users (role, verified);

-- The dashboard's administrators. The first one is made at start from the ADMIN_BOOTSTRAP_PASSWORD secret (never here).
CREATE TABLE admins (
  id            integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  username      text        NOT NULL UNIQUE CHECK (length(username) BETWEEN 3 AND 40),
  password_hash text        NOT NULL,
  must_change   boolean     NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now()
);

-- A request: rescue a swarm, or set up an apiary. Status moves pending -> accepted -> on_the_way -> done (or cancelled).
CREATE TABLE requests (
  id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  keeper_id   integer     REFERENCES users (id) ON DELETE SET NULL,
  type        text        NOT NULL CHECK (type IN ('rescue', 'apiary')),
  title       text        NOT NULL CHECK (length(title) BETWEEN 2 AND 120),
  area        text        NOT NULL CHECK (length(area) BETWEEN 2 AND 60),
  place       text        NOT NULL DEFAULT '' CHECK (length(place) <= 200),
  details     text        NOT NULL DEFAULT '' CHECK (length(details) <= 2000),
  urgent      boolean     NOT NULL DEFAULT false,
  status      text        NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'on_the_way', 'done', 'cancelled')),
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX requests_user ON requests (user_id, id);
CREATE INDEX requests_keeper ON requests (keeper_id, id);
CREATE INDEX requests_status ON requests (status, id);

-- Pesticide spraying alerts published by the administration.
CREATE TABLE alerts (
  id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  area        text        NOT NULL CHECK (length(area) BETWEEN 2 AND 60),
  location    text        NOT NULL DEFAULT '' CHECK (length(location) <= 200),
  spray_date  date        NOT NULL,
  spray_time  text        NOT NULL DEFAULT '' CHECK (length(spray_time) <= 40),
  pesticide   text        NOT NULL DEFAULT '' CHECK (length(pesticide) <= 120),
  source      text        NOT NULL DEFAULT '' CHECK (length(source) <= 120),
  level       text        NOT NULL CHECK (level IN ('high', 'medium', 'low')),
  radius_km   numeric(4,1) NOT NULL DEFAULT 1.0 CHECK (radius_km > 0 AND radius_km <= 100),
  active      boolean     NOT NULL DEFAULT true,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX alerts_active ON alerts (active, spray_date);

-- The community: posts, comments, likes.
CREATE TABLE posts (
  id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  category    text        NOT NULL CHECK (category IN ('حلول الاستدامة', 'تجارب', 'أبحاث', 'أسئلة')),
  title       text        NOT NULL CHECK (length(title) BETWEEN 2 AND 160),
  body        text        NOT NULL CHECK (length(body) BETWEEN 2 AND 5000),
  metric      text        CHECK (length(metric) <= 80),
  before_text text        CHECK (length(before_text) <= 80),
  after_text  text        CHECK (length(after_text) <= 80),
  hidden      boolean     NOT NULL DEFAULT false,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX posts_list ON posts (hidden, id);

CREATE TABLE comments (
  id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  post_id     integer     NOT NULL REFERENCES posts (id) ON DELETE CASCADE,
  user_id     integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  text        text        NOT NULL CHECK (length(text) BETWEEN 1 AND 1000),
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX comments_post ON comments (post_id, id);

CREATE TABLE post_likes (
  post_id     integer     NOT NULL REFERENCES posts (id) ON DELETE CASCADE,
  user_id     integer     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  PRIMARY KEY (post_id, user_id)
);

-- The knowledge library. sections is JSON text: [["heading", "text"], ...].
CREATE TABLE articles (
  id          integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  title       text        NOT NULL CHECK (length(title) BETWEEN 2 AND 160),
  category    text        NOT NULL CHECK (length(category) BETWEEN 2 AND 60),
  minutes     integer     NOT NULL DEFAULT 3 CHECK (minutes BETWEEN 1 AND 120),
  summary     text        NOT NULL DEFAULT '' CHECK (length(summary) <= 500),
  sections    text        NOT NULL DEFAULT '[]' CHECK (length(sections) <= 50000),
  published   boolean     NOT NULL DEFAULT true,
  created_at  timestamptz NOT NULL DEFAULT now()
);

-- Notifications: user_id NULL is for everybody.
CREATE TABLE notifications (
  id           integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id      integer     REFERENCES users (id) ON DELETE CASCADE,
  title        text        NOT NULL CHECK (length(title) BETWEEN 2 AND 120),
  body         text        NOT NULL DEFAULT '' CHECK (length(body) <= 1000),
  opens_alerts boolean     NOT NULL DEFAULT false,
  created_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX notifications_user ON notifications (user_id, id);
