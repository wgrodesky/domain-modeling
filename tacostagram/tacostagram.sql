-- ============================================================
-- tacostagram.sql
-- Purpose: Create the schema for a simple social app:
-- users, taco posts, likes, comments, follows, and a feed view.
-- Designed for SQLite.
-- ============================================================

-- Turn on foreign key enforcement for this SQLite session.
-- SQLite supports FOREIGN KEY constraints, but enforcement is off by default
-- unless you enable it with this PRAGMA.
PRAGMA foreign_keys = ON;

-- ============================================================
-- USERS TABLE
-- ============================================================

-- Create a table called "users" if it does not already exist.
-- This stores login identity and public profile info from the user story:
-- username (screen name), real name, location.
CREATE TABLE IF NOT EXISTS users (

  -- "id" is the primary key for the table.
  -- INTEGER PRIMARY KEY in SQLite is a special alias for the rowid and auto-increments.
  id            INTEGER PRIMARY KEY,

  -- "username" is the screen name; it cannot be NULL and must be unique.
  -- UNIQUE enforces that no two users share the same username.
  username      TEXT NOT NULL UNIQUE,

  -- "real_name" is required.
  real_name     TEXT NOT NULL,

  -- "location" is optional, free-form text like "Chicago, IL".
  location      TEXT,

  -- "created_at" stores when the user was created.
  -- datetime('now') returns the current UTC timestamp as text: YYYY-MM-DD HH:MM:SS.
  created_at    TEXT NOT NULL DEFAULT (datetime('now')),

  -- "updated_at" can be used later if you add update logic or triggers.
  updated_at    TEXT NOT NULL DEFAULT (datetime('now'))
);

-- Optional extra profile table if you want to expand later without cluttering users.
-- Kept minimal; not required for your listed user stories, but harmless and common.
CREATE TABLE IF NOT EXISTS user_profile (

  -- user_id is the primary key here, meaning one profile row per user.
  user_id       INTEGER PRIMARY KEY,

  -- Optional user bio text.
  bio           TEXT,

  -- Optional avatar URL or file path.
  avatar_url    TEXT,

  -- This FOREIGN KEY ensures user_profile.user_id must exist in users.id.
  -- ON DELETE CASCADE means if a user is deleted, their profile row is deleted too.
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ============================================================
-- POSTS TABLE (time-stamped taco posts)
-- ============================================================

-- Posts represent time-stamped taco content shown in feeds.
CREATE TABLE IF NOT EXISTS posts (

  -- Primary key for each post.
  id            INTEGER PRIMARY KEY,

  -- user_id is the author; each post must have an author.
  user_id       INTEGER NOT NULL,

  -- caption is optional text describing the taco.
  caption       TEXT,

  -- image_url is optional; store a URL or a local path.
  image_url     TEXT,

  -- created_at timestamps when the post is created.
  created_at    TEXT NOT NULL DEFAULT (datetime('now')),

  -- Foreign key ties each post to an existing user.
  -- ON DELETE CASCADE means if the author is deleted, their posts are deleted.
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ============================================================
-- LIKES TABLE (cannot like same post twice)
-- ============================================================

-- Likes implement: users can like another user's post, see like counts,
-- and cannot like the same post more than once.
CREATE TABLE IF NOT EXISTS likes (

  -- user_id is the user who liked the post.
  user_id       INTEGER NOT NULL,

  -- post_id is the post being liked.
  post_id       INTEGER NOT NULL,

  -- Timestamp when the like happened.
  created_at    TEXT NOT NULL DEFAULT (datetime('now')),

  -- Composite PRIMARY KEY enforces uniqueness of (user_id, post_id).
  -- This prevents the same user from liking the same post more than once.
  PRIMARY KEY (user_id, post_id),

  -- Foreign key to users; delete likes if the user is deleted.
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,

  -- Foreign key to posts; delete likes if the post is deleted.
  FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE
);

-- ============================================================
-- COMMENTS TABLE
-- ============================================================

-- Comments implement: users can comment and see others' comments on a post.
CREATE TABLE IF NOT EXISTS comments (

  -- Primary key for each comment.
  id            INTEGER PRIMARY KEY,

  -- post_id identifies which post the comment is attached to.
  post_id       INTEGER NOT NULL,

  -- user_id identifies the author of the comment.
  user_id       INTEGER NOT NULL,

  -- body is the comment text; required.
  body          TEXT NOT NULL,

  -- created_at timestamps when the comment is created.
  created_at    TEXT NOT NULL DEFAULT (datetime('now')),

  -- Foreign key ensures the post exists; cascade delete on post removal.
  FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE,

  -- Foreign key ensures the user exists; cascade delete on user removal.
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ============================================================
-- FOLLOWS TABLE
-- ============================================================

-- Follows implement: users can follow another user.
-- The feed will show only posts from followees.
CREATE TABLE IF NOT EXISTS follows (

  -- follower_id is the user doing the following.
  follower_id   INTEGER NOT NULL,

  -- followee_id is the user being followed.
  followee_id   INTEGER NOT NULL,

  -- Timestamp when the follow relationship was created.
  created_at    TEXT NOT NULL DEFAULT (datetime('now')),

  -- Composite PK prevents duplicate follow relationships.
  -- A user cannot follow the same person twice.
  PRIMARY KEY (follower_id, followee_id),

  -- CHECK prevents a user from following themselves.
  CHECK (follower_id != followee_id),

  -- Foreign key: follower must exist in users; cascade deletes.
  FOREIGN KEY (follower_id) REFERENCES users(id) ON DELETE CASCADE,

  -- Foreign key: followee must exist in users; cascade deletes.
  FOREIGN KEY (followee_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ============================================================
-- INDEXES (performance helpers)
-- ============================================================

-- Index posts by (user_id, created_at) so "posts by user, newest first" is fast.
CREATE INDEX IF NOT EXISTS idx_posts_user_created
  ON posts(user_id, created_at DESC);

-- Index comments by (post_id, created_at) so "comments for a post in order" is fast.
CREATE INDEX IF NOT EXISTS idx_comments_post_created
  ON comments(post_id, created_at ASC);

-- Index likes by post_id so counting likes per post is faster.
CREATE INDEX IF NOT EXISTS idx_likes_post
  ON likes(post_id);

-- Index follows by follower_id so finding who I follow is fast.
CREATE INDEX IF NOT EXISTS idx_follows_follower
  ON follows(follower_id);

-- ============================================================
-- VIEWS (saved queries)
-- ============================================================

-- View: like counts per post.
-- LEFT JOIN ensures posts with zero likes still appear with like_count = 0 after COALESCE.
CREATE VIEW IF NOT EXISTS post_like_counts AS
SELECT
  -- Expose the post id as post_id in the view.
  p.id AS post_id,

  -- Count how many like rows exist for that post.
  COUNT(l.user_id) AS like_count
FROM posts p

-- LEFT JOIN: keep all posts even if they have no likes.
LEFT JOIN likes l
  ON l.post_id = p.id

-- Group by post so the COUNT aggregates per post.
GROUP BY p.id;

-- View: posts with author info and likes count, useful for any feed query.
CREATE VIEW IF NOT EXISTS posts_with_author_and_likes AS
SELECT
  -- Post fields (renamed to be explicit).
  p.id AS post_id,
  p.user_id AS author_id,

  -- Author (user) profile fields.
  u.username AS author_username,
  u.real_name AS author_real_name,
  u.location AS author_location,

  -- Post content fields.
  p.caption,
  p.image_url,
  p.created_at,

  -- Like count; if NULL (no row in post_like_counts), force it to 0.
  COALESCE(plc.like_count, 0) AS like_count
FROM posts p

-- Join to users to get author information.
JOIN users u
  ON u.id = p.user_id

-- Left join to like counts so posts with zero likes still appear.
LEFT JOIN post_like_counts plc
  ON plc.post_id = p.id;

-- ============================================================
-- REFERENCE QUERIES (comments only; not executed)
-- ============================================================

-- To show "only followed users' posts in my feed" for user_id = 1:
-- SELECT pawl.*
-- FROM posts_with_author_and_likes pawl
-- JOIN follows f
--   ON f.followee_id = pawl.author_id
-- WHERE f.follower_id = 1
-- ORDER BY pawl.created_at DESC;

-- To include your own posts as well as followed users (user_id = 1):
-- SELECT pawl.*
-- FROM posts_with_author_and_likes pawl
-- WHERE pawl.author_id = 1
--    OR pawl.author_id IN (SELECT followee_id FROM follows WHERE follower_id = 1)
-- ORDER BY pawl.created_at DESC;