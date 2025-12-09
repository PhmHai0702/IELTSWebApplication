-- ============================================================
-- IELTS Learning Platform - Complete Database Schema
-- Database: IELTSWebApplication
-- SQL Server: Local (LocalDB or SQL Server Express)
-- Version: 1.0.0
-- Updated: 25/10/2025
-- ============================================================
-- This is the ONLY database file you need
-- It contains the complete schema with all tables, columns, indexes, and foreign keys
-- ============================================================

-- ============================================================
-- STEP 0: DROP EXISTING DATABASE (OPTIONAL - UNCOMMENT TO USE)
-- ============================================================
-- Uncomment the following section to DROP and recreate the database
-- WARNING: This will DELETE ALL DATA in the database!
-- 
-- To reset database completely:
-- 1. Uncomment the section below (remove /* and */)
-- 2. Run the entire script
-- 3. Database will be dropped and recreated fresh
/*
USE master;
GO

PRINT '========================================';
PRINT 'Dropping existing database...';
PRINT '========================================';

-- Close all connections to the database
IF EXISTS (SELECT * FROM sys.databases WHERE name = 'IELTSWebApplication')
BEGIN
    ALTER DATABASE IELTSWebApplication SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    PRINT '✓ Closed all connections to IELTSWebApplication';
END
GO

-- Drop the database
IF EXISTS (SELECT * FROM sys.databases WHERE name = 'IELTSWebApplication')
BEGIN
    DROP DATABASE IELTSWebApplication;
    PRINT '✓ Database IELTSWebApplication dropped successfully.';
END
ELSE
BEGIN
    PRINT '✓ Database IELTSWebApplication does not exist.';
END
GO

PRINT '========================================';
PRINT 'Database dropped. Ready to create new database.';
PRINT '========================================';
PRINT '';
GO
*/

-- ============================================================
-- STEP 1: CREATE DATABASE
-- ============================================================
USE master;
GO

IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'IELTSWebApplication')
BEGIN
    CREATE DATABASE IELTSWebApplication;
    PRINT '✓ Database IELTSWebApplication created successfully.';
END
ELSE
BEGIN
    PRINT '✓ Database IELTSWebApplication already exists.';
END
GO

USE IELTSWebApplication;
GO

-- ============================================================
-- STEP 2: DROP EXISTING TABLES (if recreating)
-- ============================================================
-- Uncomment the following section if you want to drop all tables and recreate
/*
PRINT 'Dropping existing tables...';
GO

-- Drop foreign key constraints first
IF OBJECT_ID('FK_SpeakingFeedback_SpeakingAttempt', 'F') IS NOT NULL
    ALTER TABLE SpeakingFeedback DROP CONSTRAINT FK_SpeakingFeedback_SpeakingAttempt;
IF OBJECT_ID('FK_SpeakingAttempt_ExamAttempt', 'F') IS NOT NULL
    ALTER TABLE SpeakingAttempt DROP CONSTRAINT FK_SpeakingAttempt_ExamAttempt;
IF OBJECT_ID('FK_SpeakingAttempt_Speaking', 'F') IS NOT NULL
    ALTER TABLE SpeakingAttempt DROP CONSTRAINT FK_SpeakingAttempt_Speaking;
IF OBJECT_ID('FK_WritingFeedback_ExamAttempt', 'F') IS NOT NULL
    ALTER TABLE WritingFeedback DROP CONSTRAINT FK_WritingFeedback_ExamAttempt;
IF OBJECT_ID('FK_WritingFeedback_Writing', 'F') IS NOT NULL
    ALTER TABLE WritingFeedback DROP CONSTRAINT FK_WritingFeedback_Writing;
IF OBJECT_ID('FK_Transactions_VipPlans', 'F') IS NOT NULL
    ALTER TABLE Transactions DROP CONSTRAINT FK_Transactions_VipPlans;
IF OBJECT_ID('FK_Notification_Post', 'F') IS NOT NULL
    ALTER TABLE Notification DROP CONSTRAINT FK_Notification_Post;
IF OBJECT_ID('FK_Report_Post', 'F') IS NOT NULL
    ALTER TABLE Report DROP CONSTRAINT FK_Report_Post;
IF OBJECT_ID('FK_Report_Comment', 'F') IS NOT NULL
    ALTER TABLE Report DROP CONSTRAINT FK_Report_Comment;
IF OBJECT_ID('FK_PostAttachment_Post', 'F') IS NOT NULL
    ALTER TABLE PostAttachment DROP CONSTRAINT FK_PostAttachment_Post;
IF OBJECT_ID('FK_UserPostHide_User', 'F') IS NOT NULL
    ALTER TABLE UserPostHide DROP CONSTRAINT FK_UserPostHide_User;
IF OBJECT_ID('FK_UserPostHide_Post', 'F') IS NOT NULL
    ALTER TABLE UserPostHide DROP CONSTRAINT FK_UserPostHide_Post;
IF OBJECT_ID('FK_CommentLike_Comment', 'F') IS NOT NULL
    ALTER TABLE CommentLike DROP CONSTRAINT FK_CommentLike_Comment;
IF OBJECT_ID('FK_CommentLike_User', 'F') IS NOT NULL
    ALTER TABLE CommentLike DROP CONSTRAINT FK_CommentLike_User;
IF OBJECT_ID('FK_UserSignInHistory_User', 'F') IS NOT NULL
    ALTER TABLE UserSignInHistory DROP CONSTRAINT FK_UserSignInHistory_User;

-- Drop tables
DROP TABLE IF EXISTS SpeakingFeedback;
DROP TABLE IF EXISTS SpeakingAttempt;
DROP TABLE IF EXISTS WritingFeedback;
DROP TABLE IF EXISTS UserSignInHistory;
DROP TABLE IF EXISTS Transactions;
DROP TABLE IF EXISTS VipPlans;
DROP TABLE IF EXISTS Notification;
DROP TABLE IF EXISTS Report;
DROP TABLE IF EXISTS PostAttachment;
DROP TABLE IF EXISTS UserPostHide;
DROP TABLE IF EXISTS CommentLike;
DROP TABLE IF EXISTS PostLike;
DROP TABLE IF EXISTS Comment;
DROP TABLE IF EXISTS Post_Tag;
DROP TABLE IF EXISTS Tag;
DROP TABLE IF EXISTS Post;
DROP TABLE IF EXISTS VocabGroup_Word;
DROP TABLE IF EXISTS Word;
DROP TABLE IF EXISTS VocabGroup;
DROP TABLE IF EXISTS Speaking;
DROP TABLE IF EXISTS Writing;
DROP TABLE IF EXISTS Listening;
DROP TABLE IF EXISTS Reading;
DROP TABLE IF EXISTS ExamAttempt;
DROP TABLE IF EXISTS Exam;
DROP TABLE IF EXISTS Users;

PRINT '✓ All tables dropped.';
GO
*/

-- ============================================================
-- STEP 3: CREATE TABLES
-- ============================================================

-- ======================
-- USERS TABLE
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Users')
BEGIN
    CREATE TABLE Users (
        user_id INT IDENTITY PRIMARY KEY,
        username NVARCHAR(100) NOT NULL UNIQUE,
        email NVARCHAR(150) NOT NULL UNIQUE,
        password_hash VARBINARY(256) NOT NULL,
        password_salt VARBINARY(128) NOT NULL,
        firstname NVARCHAR(100) NULL,
        lastname NVARCHAR(100) NULL,
        role NVARCHAR(50) NOT NULL DEFAULT N'user',
        avatar NVARCHAR(MAX) NULL,
        vip_expire_at DATETIME2(0) NULL,
        is_restricted BIT NOT NULL DEFAULT 0,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
        updated_at DATETIME2(0) NULL
    );
    PRINT '✓ Created Users table';
END
ELSE
    PRINT '✓ Users table already exists';
GO

-- ======================
-- EXAM CORE STRUCTURE
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Exam')
BEGIN
    CREATE TABLE Exam (
        exam_id INT IDENTITY PRIMARY KEY,
        exam_type NVARCHAR(20) NOT NULL CHECK (exam_type IN ('Reading','Listening','Writing','Speaking')),
        exam_name NVARCHAR(100) NOT NULL,
        background_image_url NVARCHAR(500) NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created Exam table';
END
ELSE
    PRINT '✓ Exam table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'ExamAttempt')
BEGIN
    CREATE TABLE ExamAttempt (
        attempt_id BIGINT IDENTITY PRIMARY KEY,
        exam_id INT NOT NULL FOREIGN KEY REFERENCES Exam(exam_id),
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
        answer_text NVARCHAR(MAX) NULL,
        score DECIMAL(5,2) NULL,
        started_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
        submitted_at DATETIME2(0) NULL
    );
    PRINT '✓ Created ExamAttempt table';
END
ELSE
    PRINT '✓ ExamAttempt table already exists';
GO

-- ======================
-- QUESTION BANKS
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Reading')
BEGIN
    CREATE TABLE Reading (
        reading_id INT IDENTITY PRIMARY KEY,
        exam_id INT NOT NULL FOREIGN KEY REFERENCES Exam(exam_id),
        reading_content NVARCHAR(MAX) NOT NULL,
        reading_question NVARCHAR(MAX) NOT NULL,
        reading_type NVARCHAR(50) NULL,
        correct_answer NVARCHAR(MAX) NULL,
        question_html NVARCHAR(MAX) NULL,
        display_order INT NOT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created Reading table';
END
ELSE
    PRINT '✓ Reading table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Listening')
BEGIN
    CREATE TABLE Listening (
        listening_id INT IDENTITY PRIMARY KEY,
        exam_id INT NOT NULL FOREIGN KEY REFERENCES Exam(exam_id),
        listening_content NVARCHAR(MAX) NOT NULL,
        listening_question NVARCHAR(MAX) NOT NULL,
        listening_type NVARCHAR(50) NULL,
        correct_answer NVARCHAR(MAX) NULL,
        question_html NVARCHAR(MAX) NULL,
        display_order INT NOT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created Listening table';
END
ELSE
    PRINT '✓ Listening table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Writing')
BEGIN
    CREATE TABLE Writing (
        writing_id INT IDENTITY PRIMARY KEY,
        exam_id INT NOT NULL FOREIGN KEY REFERENCES Exam(exam_id),
        writing_question NVARCHAR(MAX) NOT NULL,
        writing_type NVARCHAR(50) NULL,
        display_order INT NOT NULL,
        ImageUrl NVARCHAR(500) NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created Writing table';
END
ELSE
    PRINT '✓ Writing table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Speaking')
BEGIN
    CREATE TABLE Speaking (
        speaking_id INT IDENTITY PRIMARY KEY,
        exam_id INT NOT NULL FOREIGN KEY REFERENCES Exam(exam_id),
        speaking_question NVARCHAR(MAX) NOT NULL,
        speaking_type NVARCHAR(50) NULL,
        display_order INT NOT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created Speaking table';
END
ELSE
    PRINT '✓ Speaking table already exists';
GO

-- ======================
-- VOCABULARY
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'VocabGroup')
BEGIN
    CREATE TABLE VocabGroup (
        group_id INT IDENTITY PRIMARY KEY,
        groupname NVARCHAR(100) NOT NULL,
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
        created_at DATETIME2(0) DEFAULT SYSDATETIME(),
        CONSTRAINT UX_group_user UNIQUE (user_id, groupname)
    );
    PRINT '✓ Created VocabGroup table';
END
ELSE
    PRINT '✓ VocabGroup table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Word')
BEGIN
    CREATE TABLE Word (
        word_id INT IDENTITY(1,1) PRIMARY KEY,
        word NVARCHAR(100) NOT NULL,
        meaning NVARCHAR(MAX) NULL,
        audio NVARCHAR(512) NULL,
        example NVARCHAR(MAX) NULL
    );
    PRINT '✓ Created Word table';
END
ELSE
    PRINT '✓ Word table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'VocabGroup_Word')
BEGIN
    CREATE TABLE VocabGroup_Word (
        group_id INT NOT NULL FOREIGN KEY REFERENCES VocabGroup(group_id),
        word_id INT NOT NULL FOREIGN KEY REFERENCES Word(word_id),
        PRIMARY KEY (group_id, word_id)
    );
    PRINT '✓ Created VocabGroup_Word table';
END
ELSE
    PRINT '✓ VocabGroup_Word table already exists';
GO

-- ======================
-- FORUM
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Post')
BEGIN
    CREATE TABLE Post (
        post_id INT IDENTITY PRIMARY KEY,
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
        Title NVARCHAR(200) NOT NULL DEFAULT 'Untitled',
        content NVARCHAR(MAX) NOT NULL,
        Status NVARCHAR(20) DEFAULT 'pending',
        RejectionReason NVARCHAR(500) NULL,
        is_pinned BIT NOT NULL DEFAULT 0,
        is_hidden BIT NOT NULL DEFAULT 0,
        ViewCount INT NULL DEFAULT 0,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
        UpdatedAt DATETIME2(0) NULL
    );
    PRINT '✓ Created Post table';
END
ELSE
    PRINT '✓ Post table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Tag')
BEGIN
    CREATE TABLE Tag (
        tag_id INT IDENTITY PRIMARY KEY,
        tag_name NVARCHAR(50) NOT NULL UNIQUE,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created Tag table';
END
ELSE
    PRINT '✓ Tag table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Post_Tag')
BEGIN
    CREATE TABLE Post_Tag (
        post_id INT NOT NULL FOREIGN KEY REFERENCES Post(post_id),
        tag_id INT NOT NULL FOREIGN KEY REFERENCES Tag(tag_id),
        PRIMARY KEY (post_id, tag_id)
    );
    PRINT '✓ Created Post_Tag table';
END
ELSE
    PRINT '✓ Post_Tag table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Comment')
BEGIN
    CREATE TABLE Comment (
        comment_id INT IDENTITY PRIMARY KEY,
        post_id INT NOT NULL FOREIGN KEY REFERENCES Post(post_id),
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
        parent_comment_id INT NULL FOREIGN KEY REFERENCES Comment(comment_id),
        content NVARCHAR(MAX) NOT NULL,
        like_number INT NOT NULL DEFAULT 0,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created Comment table';
END
ELSE
    PRINT '✓ Comment table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'PostLike')
BEGIN
    CREATE TABLE PostLike (
        post_id INT NOT NULL FOREIGN KEY REFERENCES Post(post_id),
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
        created_at DATETIME2(0) DEFAULT SYSDATETIME(),
        PRIMARY KEY (post_id, user_id)
    );
    PRINT '✓ Created PostLike table';
END
ELSE
    PRINT '✓ PostLike table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'CommentLike')
BEGIN
    CREATE TABLE CommentLike (
        comment_like_id INT IDENTITY(1,1) PRIMARY KEY,
        comment_id INT NOT NULL FOREIGN KEY REFERENCES Comment(comment_id),
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
        CONSTRAINT UQ_CommentLike_user_comment UNIQUE (user_id, comment_id)
    );
    PRINT '✓ Created CommentLike table';
END
ELSE
    PRINT '✓ CommentLike table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'UserPostHide')
BEGIN
    CREATE TABLE UserPostHide (
        user_post_hide_id INT IDENTITY(1,1) PRIMARY KEY,
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id) ON DELETE CASCADE,
        post_id INT NOT NULL FOREIGN KEY REFERENCES Post(post_id) ON DELETE CASCADE,
        hidden_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
        CONSTRAINT UQ_UserPostHide_user_post UNIQUE (user_id, post_id)
    );
    PRINT '✓ Created UserPostHide table';
END
ELSE
    PRINT '✓ UserPostHide table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'PostAttachment')
BEGIN
    CREATE TABLE PostAttachment (
        attachment_id INT IDENTITY PRIMARY KEY,
        post_id INT NOT NULL FOREIGN KEY REFERENCES Post(post_id) ON DELETE CASCADE,
        file_name NVARCHAR(255) NOT NULL,
        file_url NVARCHAR(500) NOT NULL,
        file_type NVARCHAR(50) NOT NULL,
        file_extension NVARCHAR(10) NOT NULL,
        file_size BIGINT NOT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created PostAttachment table';
END
ELSE
    PRINT '✓ PostAttachment table already exists';
GO

-- ======================
-- REPORTS
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Report')
BEGIN
    CREATE TABLE Report (
        report_id INT IDENTITY PRIMARY KEY,
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
        post_id INT NULL FOREIGN KEY REFERENCES Post(post_id),
        comment_id INT NULL FOREIGN KEY REFERENCES Comment(comment_id),
        comment_author_user_id INT NULL,
        content NVARCHAR(MAX) NOT NULL,
        status NVARCHAR(50) NOT NULL DEFAULT N'Pending',
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created Report table';
END
ELSE
    PRINT '✓ Report table already exists';
GO

-- ======================
-- TRANSACTIONS & VIP PLANS
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'VipPlans')
BEGIN
    CREATE TABLE VipPlans (
        plan_id INT IDENTITY PRIMARY KEY,
        plan_name NVARCHAR(100) NOT NULL,
        duration_days INT NOT NULL,
        price DECIMAL(10,2) NOT NULL,
        description NVARCHAR(255) NULL,
        created_at DATETIME2(0) DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created VipPlans table';
END
ELSE
    PRINT '✓ VipPlans table already exists';
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Transactions')
BEGIN
    CREATE TABLE Transactions (
        transaction_id INT IDENTITY PRIMARY KEY,
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
        plan_id INT NULL FOREIGN KEY REFERENCES VipPlans(plan_id),
        amount DECIMAL(18,2) NOT NULL,
        currency CHAR(3) NOT NULL DEFAULT 'VND',
        payment_method NVARCHAR(30) NULL,
        provider_txn_id NVARCHAR(100) NULL,
        purpose NVARCHAR(50) NOT NULL DEFAULT N'VIP',
        status NVARCHAR(20) NOT NULL DEFAULT 'PENDING'
            CHECK (status IN ('PENDING','PAID','FAILED','REFUNDED')),
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created Transactions table';
END
ELSE
    PRINT '✓ Transactions table already exists';
GO

-- ======================
-- NOTIFICATIONS
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Notification')
BEGIN
    CREATE TABLE Notification (
        notification_id INT IDENTITY PRIMARY KEY,
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
        post_id INT NULL FOREIGN KEY REFERENCES Post(post_id),
        content NVARCHAR(MAX) NOT NULL,
        type NVARCHAR(30) NULL,
        is_read BIT NOT NULL DEFAULT 0,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created Notification table';
END
ELSE
    PRINT '✓ Notification table already exists';
GO

-- ======================
-- WRITING FEEDBACK
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'WritingFeedback')
BEGIN
    CREATE TABLE WritingFeedback (
        feedback_id INT IDENTITY PRIMARY KEY,
        attempt_id BIGINT NOT NULL FOREIGN KEY REFERENCES ExamAttempt(attempt_id),
        writing_id INT NOT NULL FOREIGN KEY REFERENCES Writing(writing_id),
        task_achievement DECIMAL(3,1) NULL,
        coherence_cohesion DECIMAL(3,1) NULL,
        lexical_resource DECIMAL(3,1) NULL,
        grammar_accuracy DECIMAL(3,1) NULL,
        overall DECIMAL(3,1) NULL,
        grammar_vocab_json NVARCHAR(MAX) NULL,
        feedback_sections NVARCHAR(MAX) NULL,
        created_at DATETIME2(0) DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created WritingFeedback table';
END
ELSE
    PRINT '✓ WritingFeedback table already exists';
GO

-- ======================
-- SIGN-IN HISTORY
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'UserSignInHistory')
BEGIN
    CREATE TABLE UserSignInHistory (
        signin_id INT IDENTITY(1,1) PRIMARY KEY,
        user_id INT NOT NULL FOREIGN KEY REFERENCES Users(user_id),
        ip_address NVARCHAR(50) NULL,
        device_info NVARCHAR(200) NULL,
        location NVARCHAR(200) NULL,
        signed_in_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created UserSignInHistory table';
END
ELSE
    PRINT '✓ UserSignInHistory table already exists';
GO

-- ======================
-- SPEAKING ATTEMPTS
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'SpeakingAttempt')
BEGIN
    CREATE TABLE SpeakingAttempt (
        speaking_attempt_id BIGINT IDENTITY PRIMARY KEY,
        attempt_id BIGINT NOT NULL FOREIGN KEY REFERENCES ExamAttempt(attempt_id),
        speaking_id INT NOT NULL FOREIGN KEY REFERENCES Speaking(speaking_id),
        audio_url NVARCHAR(500) NULL,
        transcript NVARCHAR(MAX) NULL,
        started_at DATETIME2(0) DEFAULT SYSDATETIME(),
        submitted_at DATETIME2(0) NULL
    );
    PRINT '✓ Created SpeakingAttempt table';
END
ELSE
    PRINT '✓ SpeakingAttempt table already exists';
GO

-- ======================
-- SPEAKING FEEDBACK
-- ======================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'SpeakingFeedback')
BEGIN
    CREATE TABLE SpeakingFeedback (
        feedback_id INT IDENTITY PRIMARY KEY,
        speaking_attempt_id BIGINT NOT NULL FOREIGN KEY REFERENCES SpeakingAttempt(speaking_attempt_id),
        pronunciation DECIMAL(3,1) NULL,
        fluency DECIMAL(3,1) NULL,
        lexical_resource DECIMAL(3,1) NULL,
        grammar_accuracy DECIMAL(3,1) NULL,
        coherence DECIMAL(3,1) NULL,
        overall DECIMAL(3,1) NULL,
        ai_analysis_json NVARCHAR(MAX) NULL,
        created_at DATETIME2(0) DEFAULT SYSDATETIME()
    );
    PRINT '✓ Created SpeakingFeedback table';
END
ELSE
    PRINT '✓ SpeakingFeedback table already exists';
GO

-- ============================================================
-- STEP 4: ADD MISSING COLUMNS (if tables exist)
-- ============================================================

-- Users table
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Users') AND name = 'is_restricted')
BEGIN
    ALTER TABLE Users ADD is_restricted BIT NOT NULL DEFAULT 0;
    PRINT '✓ Added is_restricted to Users';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Users') AND name = 'avatar')
BEGIN
    ALTER TABLE Users ADD avatar NVARCHAR(MAX) NULL;
    PRINT '✓ Added avatar to Users';
END
GO

-- Exam table
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Exam') AND name = 'background_image_url')
BEGIN
    ALTER TABLE Exam ADD background_image_url NVARCHAR(500) NULL;
    PRINT '✓ Added background_image_url to Exam';
END
GO

-- Post table
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Post') AND name = 'is_pinned')
BEGIN
    ALTER TABLE Post ADD is_pinned BIT NOT NULL DEFAULT 0;
    PRINT '✓ Added is_pinned to Post';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Post') AND name = 'is_hidden')
BEGIN
    ALTER TABLE Post ADD is_hidden BIT NOT NULL DEFAULT 0;
    PRINT '✓ Added is_hidden to Post';
END
GO

-- Tag table
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Tag') AND name = 'created_at')
BEGIN
    ALTER TABLE Tag ADD created_at DATETIME2(0) NOT NULL DEFAULT SYSDATETIME();
    PRINT '✓ Added created_at to Tag';
END
GO

-- Report table
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Report') AND name = 'post_id')
BEGIN
    ALTER TABLE Report ADD post_id INT NULL;
    PRINT '✓ Added post_id to Report';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Report') AND name = 'comment_author_user_id')
BEGIN
    ALTER TABLE Report ADD comment_author_user_id INT NULL;
    PRINT '✓ Added comment_author_user_id to Report';
END
GO

-- Notification table
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Notification') AND name = 'post_id')
BEGIN
    ALTER TABLE Notification ADD post_id INT NULL;
    PRINT '✓ Added post_id to Notification';
END
GO

-- Writing table
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Writing') AND (name = 'ImageUrl' OR name = 'image_url'))
BEGIN
    ALTER TABLE Writing ADD ImageUrl NVARCHAR(500) NULL;
    PRINT '✓ Added ImageUrl to Writing';
END
GO

-- Transactions table
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'Transactions') AND name = 'plan_id')
BEGIN
    ALTER TABLE Transactions ADD plan_id INT NULL;
    PRINT '✓ Added plan_id to Transactions';
END
GO

-- ============================================================
-- STEP 5: ADD FOREIGN KEYS (if missing)
-- ============================================================

-- Report foreign keys
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID(N'Report') AND name = 'FK_Report_Post')
BEGIN
    ALTER TABLE Report ADD CONSTRAINT FK_Report_Post FOREIGN KEY (post_id) REFERENCES Post(post_id);
    PRINT '✓ Added FK_Report_Post';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID(N'Report') AND name = 'FK_Report_Comment')
BEGIN
    ALTER TABLE Report ADD CONSTRAINT FK_Report_Comment FOREIGN KEY (comment_id) REFERENCES Comment(comment_id);
    PRINT '✓ Added FK_Report_Comment';
END
GO

-- Notification foreign key
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID(N'Notification') AND name = 'FK_Notification_Post')
BEGIN
    ALTER TABLE Notification ADD CONSTRAINT FK_Notification_Post FOREIGN KEY (post_id) REFERENCES Post(post_id);
    PRINT '✓ Added FK_Notification_Post';
END
GO

-- Transactions foreign key
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID(N'Transactions') AND name = 'FK_Transactions_VipPlans')
BEGIN
    ALTER TABLE Transactions ADD CONSTRAINT FK_Transactions_VipPlans FOREIGN KEY (plan_id) REFERENCES VipPlans(plan_id);
    PRINT '✓ Added FK_Transactions_VipPlans';
END
GO

-- ============================================================
-- STEP 6: CREATE INDEXES
-- ============================================================

-- Post indexes
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'Post') AND name = 'IX_Post_Status')
BEGIN
    CREATE INDEX IX_Post_Status ON Post(Status);
    PRINT '✓ Created IX_Post_Status';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'Post') AND name = 'IX_Post_UserId_Status')
BEGIN
    CREATE INDEX IX_Post_UserId_Status ON Post(user_id, Status);
    PRINT '✓ Created IX_Post_UserId_Status';
END
GO

-- Tag indexes
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'Tag') AND name = 'IX_Tag_CreatedAt')
BEGIN
    CREATE INDEX IX_Tag_CreatedAt ON Tag(created_at);
    PRINT '✓ Created IX_Tag_CreatedAt';
END
GO

-- Transactions indexes
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'Transactions') AND name = 'IX_Transaction_User_CreatedAt')
BEGIN
    CREATE INDEX IX_Transaction_User_CreatedAt ON Transactions(user_id, created_at);
    PRINT '✓ Created IX_Transaction_User_CreatedAt';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'Transactions') AND name = 'IX_Transaction_Status_CreatedAt')
BEGIN
    CREATE INDEX IX_Transaction_Status_CreatedAt ON Transactions(status, created_at);
    PRINT '✓ Created IX_Transaction_Status_CreatedAt';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'Transactions') AND name = 'IX_Transaction_CreatedAt')
BEGIN
    CREATE INDEX IX_Transaction_CreatedAt ON Transactions(created_at);
    PRINT '✓ Created IX_Transaction_CreatedAt';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'Transactions') AND name = 'UQ_Transactions_ProviderTxnId')
BEGIN
    CREATE UNIQUE INDEX UQ_Transactions_ProviderTxnId ON Transactions(provider_txn_id) WHERE provider_txn_id IS NOT NULL;
    PRINT '✓ Created UQ_Transactions_ProviderTxnId';
END
GO

-- PostAttachment index
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'PostAttachment') AND name = 'IX_PostAttachment_PostId')
BEGIN
    CREATE INDEX IX_PostAttachment_PostId ON PostAttachment(post_id);
    PRINT '✓ Created IX_PostAttachment_PostId';
END
GO

-- ============================================================
-- STEP 7: VERIFICATION
-- ============================================================
PRINT '';
PRINT '========================================';
PRINT 'Database Setup Complete!';
PRINT '========================================';
PRINT '';
PRINT 'Summary:';
PRINT '- All tables created/verified';
PRINT '- All columns added/verified';
PRINT '- All foreign keys added/verified';
PRINT '- All indexes created/verified';
PRINT '';
PRINT 'Next steps:';
PRINT '1. Restart your backend application';
PRINT '2. Test registration and login';
PRINT '';

