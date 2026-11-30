-- The first release on the server (001_init.sql) was another version of this project with a different schema
-- (accounts by e-mail). It is replaced, with the owner's agreement, by the schema of this project (003). Those tables held
-- no data the project keeps. Listed in tapnova.server.json under migrations.destructive.
DROP TABLE IF EXISTS notifications, articles, post_likes, comments, posts, alerts, requests, admins, users CASCADE;
