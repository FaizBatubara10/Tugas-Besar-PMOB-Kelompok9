-- =====================================================================
-- UnandSpace Database Schema
-- Platform komunitas diskusi Universitas Andalas
-- =====================================================================

CREATE DATABASE IF NOT EXISTS unandspace
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE unandspace;

-- ─── USERS ──────────────────────────────────────────────────────────
CREATE TABLE users (
  id          CHAR(36)     NOT NULL PRIMARY KEY,
  email       VARCHAR(255) NOT NULL UNIQUE,
  password    VARCHAR(255) NOT NULL,
  full_name   VARCHAR(100) NOT NULL,
  username    VARCHAR(50)  NOT NULL UNIQUE,
  bio         TEXT         DEFAULT NULL,
  avatar_url  LONGTEXT     DEFAULT NULL,
  linkedin_url VARCHAR(500) DEFAULT NULL,
  karma       INT          NOT NULL DEFAULT 0,
  is_verified TINYINT(1)   NOT NULL DEFAULT 0,
  created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  INDEX idx_users_email (email),
  INDEX idx_users_username (username)
) ENGINE=InnoDB;

-- ─── OTP CODES ──────────────────────────────────────────────────────
CREATE TABLE otp_codes (
  id         CHAR(36)     NOT NULL PRIMARY KEY,
  email      VARCHAR(255) NOT NULL,
  code       VARCHAR(6)   NOT NULL,
  purpose    ENUM('registration', 'reset_password') NOT NULL DEFAULT 'registration',
  expires_at TIMESTAMP    NOT NULL,
  used       TINYINT(1)   NOT NULL DEFAULT 0,
  created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

  INDEX idx_otp_email (email),
  INDEX idx_otp_expires (expires_at)
) ENGINE=InnoDB;

-- ─── COMMUNITIES ────────────────────────────────────────────────────
CREATE TABLE communities (
  id          CHAR(36)     NOT NULL PRIMARY KEY,
  name        VARCHAR(100) NOT NULL UNIQUE,
  description TEXT         NOT NULL,
  category    ENUM('hima','bem','ukm','study_group','hobby') NOT NULL,
  is_public   TINYINT(1)   NOT NULL DEFAULT 1,
  icon_url    VARCHAR(500) DEFAULT NULL,
  cover_url   VARCHAR(500) DEFAULT NULL,
  rules       TEXT         DEFAULT NULL,
  creator_id  CHAR(36)     NOT NULL,
  member_count INT         NOT NULL DEFAULT 1,
  is_deleted  TINYINT(1)   NOT NULL DEFAULT 0,
  created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  FOREIGN KEY (creator_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_communities_creator (creator_id),
  INDEX idx_communities_category (category)
) ENGINE=InnoDB;

-- ─── COMMUNITY MEMBERS ─────────────────────────────────────────────
CREATE TABLE community_members (
  id           CHAR(36)    NOT NULL PRIMARY KEY,
  community_id CHAR(36)    NOT NULL,
  user_id      CHAR(36)    NOT NULL,
  role         ENUM('member','moderator','creator') NOT NULL DEFAULT 'member',
  joined_at    TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,

  UNIQUE KEY uq_community_member (community_id, user_id),
  FOREIGN KEY (community_id) REFERENCES communities(id) ON DELETE CASCADE,
  FOREIGN KEY (user_id)      REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ─── THREADS ────────────────────────────────────────────────────────
CREATE TABLE threads (
  id            CHAR(36)     NOT NULL PRIMARY KEY,
  title         VARCHAR(300) NOT NULL,
  content       TEXT         NOT NULL,
  community_id  CHAR(36)     DEFAULT NULL, -- NULL = utas umum (tanpa komunitas)
  author_id     CHAR(36)     NOT NULL,
  is_anonymous  TINYINT(1)   NOT NULL DEFAULT 0,
  is_pinned     TINYINT(1)   NOT NULL DEFAULT 0,
  is_edited     TINYINT(1)   NOT NULL DEFAULT 0,
  is_deleted    TINYINT(1)   NOT NULL DEFAULT 0,
  upvotes       INT          NOT NULL DEFAULT 0,
  downvotes     INT          NOT NULL DEFAULT 0,
  comment_count INT          NOT NULL DEFAULT 0,
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  FOREIGN KEY (community_id) REFERENCES communities(id) ON DELETE CASCADE,
  FOREIGN KEY (author_id)    REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_threads_community (community_id),
  INDEX idx_threads_author (author_id),
  INDEX idx_threads_created (created_at DESC)
) ENGINE=InnoDB;

-- ─── THREAD PHOTOS ──────────────────────────────────────────────────
CREATE TABLE thread_photos (
  id        CHAR(36)     NOT NULL PRIMARY KEY,
  thread_id CHAR(36)     NOT NULL,
  url       VARCHAR(500) NOT NULL,
  position  TINYINT      NOT NULL DEFAULT 0,

  FOREIGN KEY (thread_id) REFERENCES threads(id) ON DELETE CASCADE,
  INDEX idx_photos_thread (thread_id)
) ENGINE=InnoDB;

-- ─── COMMENTS ───────────────────────────────────────────────────────
CREATE TABLE comments (
  id                CHAR(36)  NOT NULL PRIMARY KEY,
  thread_id         CHAR(36)  NOT NULL,
  author_id         CHAR(36)  NOT NULL,
  parent_id         CHAR(36)  DEFAULT NULL,
  content           TEXT      NOT NULL,
  is_anonymous      TINYINT(1) NOT NULL DEFAULT 0,
  is_accepted       TINYINT(1) NOT NULL DEFAULT 0,
  is_edited         TINYINT(1) NOT NULL DEFAULT 0,
  is_deleted        TINYINT(1) NOT NULL DEFAULT 0,
  upvotes           INT       NOT NULL DEFAULT 0,
  downvotes         INT       NOT NULL DEFAULT 0,
  depth             TINYINT   NOT NULL DEFAULT 0,
  created_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  FOREIGN KEY (thread_id) REFERENCES threads(id) ON DELETE CASCADE,
  FOREIGN KEY (author_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (parent_id) REFERENCES comments(id) ON DELETE CASCADE,
  INDEX idx_comments_thread (thread_id),
  INDEX idx_comments_parent (parent_id)
) ENGINE=InnoDB;

-- ─── VOTES ──────────────────────────────────────────────────────────
CREATE TABLE votes (
  id          CHAR(36)   NOT NULL PRIMARY KEY,
  user_id     CHAR(36)   NOT NULL,
  target_type ENUM('thread','comment') NOT NULL,
  target_id   CHAR(36)   NOT NULL,
  value       TINYINT    NOT NULL COMMENT '1 = upvote, -1 = downvote',
  created_at  TIMESTAMP  NOT NULL DEFAULT CURRENT_TIMESTAMP,

  UNIQUE KEY uq_vote (user_id, target_type, target_id),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_votes_target (target_type, target_id)
) ENGINE=InnoDB;

-- ─── REPORTS ────────────────────────────────────────────────────────
CREATE TABLE reports (
  id              CHAR(36)     NOT NULL PRIMARY KEY,
  reporter_id     CHAR(36)     NOT NULL,
  community_id    CHAR(36)     DEFAULT NULL, -- NULL = laporan utas umum
  target_type     ENUM('thread','comment') NOT NULL,
  target_id       CHAR(36)     NOT NULL,
  reason          ENUM('spam','hoaks','sara','pelecehan','mendesak','lainnya') NOT NULL,
  description     TEXT         DEFAULT NULL,
  status          ENUM('menunggu','diproses','ditolak') NOT NULL DEFAULT 'menunggu',
  moderator_id    CHAR(36)     DEFAULT NULL,
  moderator_note  TEXT         DEFAULT NULL,
  created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  FOREIGN KEY (reporter_id)  REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (community_id) REFERENCES communities(id) ON DELETE CASCADE,
  FOREIGN KEY (moderator_id) REFERENCES users(id) ON DELETE SET NULL,
  INDEX idx_reports_community (community_id, status),
  INDEX idx_reports_reporter (reporter_id)
) ENGINE=InnoDB;

-- ─── USER FOLLOWS ───────────────────────────────────────────────────
CREATE TABLE user_follows (
  id           CHAR(36)  NOT NULL PRIMARY KEY,
  follower_id  CHAR(36)  NOT NULL,
  following_id CHAR(36)  NOT NULL,
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

  UNIQUE KEY uq_user_follow (follower_id, following_id),
  FOREIGN KEY (follower_id)  REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (following_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ─── NOTIFICATIONS ──────────────────────────────────────────────────
CREATE TABLE notifications (
  id             CHAR(36)     NOT NULL PRIMARY KEY,
  user_id        CHAR(36)     NOT NULL,
  type           ENUM('comment','reply','accepted_answer','announcement',
                      'pinned','report_status','new_follower','upvote') NOT NULL,
  title          VARCHAR(255) NOT NULL,
  message        TEXT         NOT NULL,
  actor_id       CHAR(36)     DEFAULT NULL,
  target_type    ENUM('thread','comment','community','report','user') DEFAULT NULL,
  target_id      CHAR(36)     DEFAULT NULL,
  is_read        TINYINT(1)   NOT NULL DEFAULT 0,
  created_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (actor_id) REFERENCES users(id) ON DELETE SET NULL,
  INDEX idx_notif_user (user_id, is_read, created_at DESC)
) ENGINE=InnoDB;

-- ─── USER FCM DEVICES ───────────────────────────────────────────────
CREATE TABLE user_fcm_devices (
  id              CHAR(36)     NOT NULL PRIMARY KEY,
  user_id         CHAR(36)     NOT NULL,
  installation_id VARCHAR(255) NOT NULL UNIQUE,
  platform        VARCHAR(20)  NOT NULL DEFAULT 'android',
  created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_fcm_user (user_id)
) ENGINE=InnoDB
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

