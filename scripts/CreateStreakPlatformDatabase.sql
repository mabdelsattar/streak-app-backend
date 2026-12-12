/*
    Streak Platform — idempotent SQL Server setup
    ----------------------------------------------
    Creates database [StreakPlatform] (local connection string), all application
    tables, indexes, foreign keys, lookup rows, and the EF Core migration history.

    Safe to run more than once. Existing database, tables, columns, indexes,
    constraints, and lookup rows are left in place.

    Run in SSMS or sqlcmd (the script uses GO):

        sqlcmd -S .\SQLEXPRESS -E -C -i CreateStreakPlatformDatabase.sql

    The API stores enum values as int on the main tables and reads point packs
    from configuration. Lookup* tables are the reference lists for those codes.
    They are not foreign-keyed, so Entity Framework can keep writing the ints.

    After this script, startup Database.Migrate() sees the history rows below
    and does not try to create the tables again.
*/

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF DB_ID(N'StreakPlatform') IS NULL
BEGIN
    PRINT N'Creating database [StreakPlatform].';
    CREATE DATABASE [StreakPlatform];
END
ELSE
BEGIN
    PRINT N'Database [StreakPlatform] already exists.';
END
GO

USE [StreakPlatform];
GO

/* =============================================================================
   Tables — created only when missing. Columns match the EF Core model.
   ============================================================================= */

IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    PRINT N'Creating table [dbo].[Users].';
    CREATE TABLE [dbo].[Users]
    (
        [Id]            uniqueidentifier NOT NULL,
        [FirebaseUid]   nvarchar(128)    NOT NULL,
        [Email]         nvarchar(256)    NOT NULL,
        [DisplayName]   nvarchar(60)     NULL,
        [PointsBalance] int              NOT NULL CONSTRAINT [DF_Users_PointsBalance] DEFAULT (100),
        [CreatedAt]     datetime2        NOT NULL,
        [UpdatedAt]     datetime2        NOT NULL,
        CONSTRAINT [PK_Users] PRIMARY KEY ([Id])
    );
END
GO

IF OBJECT_ID(N'dbo.Streaks', N'U') IS NULL
BEGIN
    PRINT N'Creating table [dbo].[Streaks].';
    CREATE TABLE [dbo].[Streaks]
    (
        [Id]                  uniqueidentifier NOT NULL,
        [Name]                nvarchar(100)    NOT NULL,
        [Description]         nvarchar(500)    NULL,
        [CreatedBy]           uniqueidentifier NOT NULL,
        [InviteCode]          nvarchar(16)     NOT NULL,
        [CheckInType]         int              NOT NULL CONSTRAINT [DF_Streaks_CheckInType] DEFAULT (0),
        [CheckInButtonLabel]  nvarchar(40)     NULL,
        [IsPublic]            bit              NOT NULL CONSTRAINT [DF_Streaks_IsPublic] DEFAULT (0),
        [CreatedAt]           datetime2        NOT NULL,
        CONSTRAINT [PK_Streaks] PRIMARY KEY ([Id])
    );
END
GO

IF OBJECT_ID(N'dbo.Participants', N'U') IS NULL
BEGIN
    PRINT N'Creating table [dbo].[Participants].';
    CREATE TABLE [dbo].[Participants]
    (
        [Id]             uniqueidentifier NOT NULL,
        [UserId]         uniqueidentifier NOT NULL,
        [StreakId]       uniqueidentifier NOT NULL,
        [JoinedAt]       datetime2        NOT NULL,
        [IsActive]       bit              NOT NULL CONSTRAINT [DF_Participants_IsActive] DEFAULT (1),
        [InactiveAt]     datetime2        NULL,
        [InactiveReason] nvarchar(40)     NULL,
        CONSTRAINT [PK_Participants] PRIMARY KEY ([Id])
    );
END
GO

IF OBJECT_ID(N'dbo.CheckIns', N'U') IS NULL
BEGIN
    PRINT N'Creating table [dbo].[CheckIns].';
    CREATE TABLE [dbo].[CheckIns]
    (
        [Id]                   uniqueidentifier NOT NULL,
        [UserId]               uniqueidentifier NOT NULL,
        [StreakId]             uniqueidentifier NOT NULL,
        [Date]                 date             NOT NULL,
        [CreatedAt]            datetime2        NOT NULL,
        [Note]                 nvarchar(500)    NULL,
        [MediaUrl]             nvarchar(500)    NULL,
        [MediaContentType]     nvarchar(100)    NULL,
        [MediaDurationSeconds] int              NULL,
        CONSTRAINT [PK_CheckIns] PRIMARY KEY ([Id])
    );
END
GO

IF OBJECT_ID(N'dbo.StreakProtections', N'U') IS NULL
BEGIN
    PRINT N'Creating table [dbo].[StreakProtections].';
    CREATE TABLE [dbo].[StreakProtections]
    (
        [Id]            uniqueidentifier NOT NULL,
        [UserId]        uniqueidentifier NOT NULL,
        [StreakId]      uniqueidentifier NOT NULL,
        [Status]        int              NOT NULL,
        [PointsCost]    int              NOT NULL,
        [ScheduledAt]   datetime2        NOT NULL,
        [AppliedToDate] date             NULL,
        [AppliedAt]     datetime2        NULL,
        [CreatedAt]     datetime2        NOT NULL,
        CONSTRAINT [PK_StreakProtections] PRIMARY KEY ([Id])
    );
END
GO

IF OBJECT_ID(N'dbo.PointsTransactions', N'U') IS NULL
BEGIN
    PRINT N'Creating table [dbo].[PointsTransactions].';
    CREATE TABLE [dbo].[PointsTransactions]
    (
        [Id]                  uniqueidentifier NOT NULL,
        [UserId]              uniqueidentifier NOT NULL,
        [Delta]               int              NOT NULL,
        [Reason]              int              NOT NULL,
        [RelatedStreakId]     uniqueidentifier NULL,
        [RelatedProtectionId] uniqueidentifier NULL,
        [CreatedAt]           datetime2        NOT NULL,
        CONSTRAINT [PK_PointsTransactions] PRIMARY KEY ([Id])
    );
END
GO

IF OBJECT_ID(N'dbo.CheckInReactions', N'U') IS NULL
BEGIN
    PRINT N'Creating table [dbo].[CheckInReactions].';
    CREATE TABLE [dbo].[CheckInReactions]
    (
        [Id]            uniqueidentifier NOT NULL,
        [CheckInId]     uniqueidentifier NOT NULL,
        [ReactorUserId] uniqueidentifier NOT NULL,
        [Type]          int              NOT NULL,
        [CreatedAt]     datetime2        NOT NULL,
        [UpdatedAt]     datetime2        NOT NULL,
        CONSTRAINT [PK_CheckInReactions] PRIMARY KEY ([Id])
    );
END
GO

IF OBJECT_ID(N'dbo.PointsPurchases', N'U') IS NULL
BEGIN
    PRINT N'Creating table [dbo].[PointsPurchases].';
    CREATE TABLE [dbo].[PointsPurchases]
    (
        [Id]                uniqueidentifier NOT NULL,
        [UserId]            uniqueidentifier NOT NULL,
        [PackId]            nvarchar(40)     NOT NULL,
        [PointsAdded]       int              NOT NULL,
        [AmountUsdCents]    int              NOT NULL,
        [Provider]          nvarchar(20)     NOT NULL,
        [ExternalReceiptId] nvarchar(100)    NOT NULL,
        [CreatedAt]         datetime2        NOT NULL,
        CONSTRAINT [PK_PointsPurchases] PRIMARY KEY ([Id])
    );
END
GO

/* =============================================================================
   Columns — added only when an older copy of the table is missing them.
   ============================================================================= */

IF COL_LENGTH(N'dbo.Users', N'PointsBalance') IS NULL
    ALTER TABLE [dbo].[Users] ADD [PointsBalance] int NOT NULL CONSTRAINT [DF_Users_PointsBalance] DEFAULT (100);
GO

IF COL_LENGTH(N'dbo.Streaks', N'CheckInType') IS NULL
    ALTER TABLE [dbo].[Streaks] ADD [CheckInType] int NOT NULL CONSTRAINT [DF_Streaks_CheckInType] DEFAULT (0);
GO

IF COL_LENGTH(N'dbo.Streaks', N'CheckInButtonLabel') IS NULL
    ALTER TABLE [dbo].[Streaks] ADD [CheckInButtonLabel] nvarchar(40) NULL;
GO

IF COL_LENGTH(N'dbo.Streaks', N'IsPublic') IS NULL
    ALTER TABLE [dbo].[Streaks] ADD [IsPublic] bit NOT NULL CONSTRAINT [DF_Streaks_IsPublic] DEFAULT (0);
GO

IF COL_LENGTH(N'dbo.Participants', N'IsActive') IS NULL
    ALTER TABLE [dbo].[Participants] ADD [IsActive] bit NOT NULL CONSTRAINT [DF_Participants_IsActive] DEFAULT (1);
GO

IF COL_LENGTH(N'dbo.Participants', N'InactiveAt') IS NULL
    ALTER TABLE [dbo].[Participants] ADD [InactiveAt] datetime2 NULL;
GO

IF COL_LENGTH(N'dbo.Participants', N'InactiveReason') IS NULL
    ALTER TABLE [dbo].[Participants] ADD [InactiveReason] nvarchar(40) NULL;
GO

IF COL_LENGTH(N'dbo.CheckIns', N'Note') IS NULL
    ALTER TABLE [dbo].[CheckIns] ADD [Note] nvarchar(500) NULL;
GO

IF COL_LENGTH(N'dbo.CheckIns', N'MediaUrl') IS NULL
    ALTER TABLE [dbo].[CheckIns] ADD [MediaUrl] nvarchar(500) NULL;
GO

IF COL_LENGTH(N'dbo.CheckIns', N'MediaContentType') IS NULL
    ALTER TABLE [dbo].[CheckIns] ADD [MediaContentType] nvarchar(100) NULL;
GO

IF COL_LENGTH(N'dbo.CheckIns', N'MediaDurationSeconds') IS NULL
    ALTER TABLE [dbo].[CheckIns] ADD [MediaDurationSeconds] int NULL;
GO

/* =============================================================================
   Indexes
   ============================================================================= */

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Users_Email' AND object_id = OBJECT_ID(N'dbo.Users'))
    CREATE UNIQUE INDEX [IX_Users_Email] ON [dbo].[Users] ([Email]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Users_FirebaseUid' AND object_id = OBJECT_ID(N'dbo.Users'))
    CREATE UNIQUE INDEX [IX_Users_FirebaseUid] ON [dbo].[Users] ([FirebaseUid]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Streaks_CreatedBy' AND object_id = OBJECT_ID(N'dbo.Streaks'))
    CREATE INDEX [IX_Streaks_CreatedBy] ON [dbo].[Streaks] ([CreatedBy]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Streaks_InviteCode' AND object_id = OBJECT_ID(N'dbo.Streaks'))
    CREATE UNIQUE INDEX [IX_Streaks_InviteCode] ON [dbo].[Streaks] ([InviteCode]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Streaks_IsPublic_CreatedAt' AND object_id = OBJECT_ID(N'dbo.Streaks'))
    CREATE INDEX [IX_Streaks_IsPublic_CreatedAt] ON [dbo].[Streaks] ([IsPublic], [CreatedAt]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Participants_UserId_StreakId' AND object_id = OBJECT_ID(N'dbo.Participants'))
    CREATE UNIQUE INDEX [IX_Participants_UserId_StreakId] ON [dbo].[Participants] ([UserId], [StreakId]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Participants_StreakId_IsActive' AND object_id = OBJECT_ID(N'dbo.Participants'))
    CREATE INDEX [IX_Participants_StreakId_IsActive] ON [dbo].[Participants] ([StreakId], [IsActive]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CheckIns_UserId_StreakId_Date' AND object_id = OBJECT_ID(N'dbo.CheckIns'))
    CREATE UNIQUE INDEX [IX_CheckIns_UserId_StreakId_Date] ON [dbo].[CheckIns] ([UserId], [StreakId], [Date]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CheckIns_StreakId_Date' AND object_id = OBJECT_ID(N'dbo.CheckIns'))
    CREATE INDEX [IX_CheckIns_StreakId_Date] ON [dbo].[CheckIns] ([StreakId], [Date]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CheckIns_StreakId_CreatedAt' AND object_id = OBJECT_ID(N'dbo.CheckIns'))
    CREATE INDEX [IX_CheckIns_StreakId_CreatedAt] ON [dbo].[CheckIns] ([StreakId], [CreatedAt]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_StreakProtections_StreakId' AND object_id = OBJECT_ID(N'dbo.StreakProtections'))
    CREATE INDEX [IX_StreakProtections_StreakId] ON [dbo].[StreakProtections] ([StreakId]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_StreakProtections_UserId_StreakId_AppliedToDate' AND object_id = OBJECT_ID(N'dbo.StreakProtections'))
    CREATE INDEX [IX_StreakProtections_UserId_StreakId_AppliedToDate] ON [dbo].[StreakProtections] ([UserId], [StreakId], [AppliedToDate]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_StreakProtections_OnePendingPerUserStreak' AND object_id = OBJECT_ID(N'dbo.StreakProtections'))
    CREATE UNIQUE INDEX [IX_StreakProtections_OnePendingPerUserStreak]
        ON [dbo].[StreakProtections] ([UserId], [StreakId], [Status])
        WHERE [Status] = 0;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_PointsTransactions_UserId_CreatedAt' AND object_id = OBJECT_ID(N'dbo.PointsTransactions'))
    CREATE INDEX [IX_PointsTransactions_UserId_CreatedAt] ON [dbo].[PointsTransactions] ([UserId], [CreatedAt]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CheckInReactions_CheckInId_ReactorUserId' AND object_id = OBJECT_ID(N'dbo.CheckInReactions'))
    CREATE UNIQUE INDEX [IX_CheckInReactions_CheckInId_ReactorUserId] ON [dbo].[CheckInReactions] ([CheckInId], [ReactorUserId]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CheckInReactions_CheckInId' AND object_id = OBJECT_ID(N'dbo.CheckInReactions'))
    CREATE INDEX [IX_CheckInReactions_CheckInId] ON [dbo].[CheckInReactions] ([CheckInId]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CheckInReactions_ReactorUserId' AND object_id = OBJECT_ID(N'dbo.CheckInReactions'))
    CREATE INDEX [IX_CheckInReactions_ReactorUserId] ON [dbo].[CheckInReactions] ([ReactorUserId]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_PointsPurchases_UserId_CreatedAt' AND object_id = OBJECT_ID(N'dbo.PointsPurchases'))
    CREATE INDEX [IX_PointsPurchases_UserId_CreatedAt] ON [dbo].[PointsPurchases] ([UserId], [CreatedAt]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_PointsPurchases_ExternalReceiptId' AND object_id = OBJECT_ID(N'dbo.PointsPurchases'))
    CREATE INDEX [IX_PointsPurchases_ExternalReceiptId] ON [dbo].[PointsPurchases] ([ExternalReceiptId]);
GO

/* =============================================================================
   Foreign keys. Restrict in the domain is NO ACTION in SQL Server.
   ============================================================================= */

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Streaks_Users_CreatedBy')
    ALTER TABLE [dbo].[Streaks] WITH CHECK
        ADD CONSTRAINT [FK_Streaks_Users_CreatedBy]
        FOREIGN KEY ([CreatedBy]) REFERENCES [dbo].[Users] ([Id]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Participants_Users_UserId')
    ALTER TABLE [dbo].[Participants] WITH CHECK
        ADD CONSTRAINT [FK_Participants_Users_UserId]
        FOREIGN KEY ([UserId]) REFERENCES [dbo].[Users] ([Id]) ON DELETE CASCADE;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Participants_Streaks_StreakId')
    ALTER TABLE [dbo].[Participants] WITH CHECK
        ADD CONSTRAINT [FK_Participants_Streaks_StreakId]
        FOREIGN KEY ([StreakId]) REFERENCES [dbo].[Streaks] ([Id]) ON DELETE CASCADE;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_CheckIns_Users_UserId')
    ALTER TABLE [dbo].[CheckIns] WITH CHECK
        ADD CONSTRAINT [FK_CheckIns_Users_UserId]
        FOREIGN KEY ([UserId]) REFERENCES [dbo].[Users] ([Id]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_CheckIns_Streaks_StreakId')
    ALTER TABLE [dbo].[CheckIns] WITH CHECK
        ADD CONSTRAINT [FK_CheckIns_Streaks_StreakId]
        FOREIGN KEY ([StreakId]) REFERENCES [dbo].[Streaks] ([Id]) ON DELETE CASCADE;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_StreakProtections_Users_UserId')
    ALTER TABLE [dbo].[StreakProtections] WITH CHECK
        ADD CONSTRAINT [FK_StreakProtections_Users_UserId]
        FOREIGN KEY ([UserId]) REFERENCES [dbo].[Users] ([Id]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_StreakProtections_Streaks_StreakId')
    ALTER TABLE [dbo].[StreakProtections] WITH CHECK
        ADD CONSTRAINT [FK_StreakProtections_Streaks_StreakId]
        FOREIGN KEY ([StreakId]) REFERENCES [dbo].[Streaks] ([Id]) ON DELETE CASCADE;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_PointsTransactions_Users_UserId')
    ALTER TABLE [dbo].[PointsTransactions] WITH CHECK
        ADD CONSTRAINT [FK_PointsTransactions_Users_UserId]
        FOREIGN KEY ([UserId]) REFERENCES [dbo].[Users] ([Id]) ON DELETE CASCADE;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_CheckInReactions_CheckIns_CheckInId')
    ALTER TABLE [dbo].[CheckInReactions] WITH CHECK
        ADD CONSTRAINT [FK_CheckInReactions_CheckIns_CheckInId]
        FOREIGN KEY ([CheckInId]) REFERENCES [dbo].[CheckIns] ([Id]) ON DELETE CASCADE;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_CheckInReactions_Users_ReactorUserId')
    ALTER TABLE [dbo].[CheckInReactions] WITH CHECK
        ADD CONSTRAINT [FK_CheckInReactions_Users_ReactorUserId]
        FOREIGN KEY ([ReactorUserId]) REFERENCES [dbo].[Users] ([Id]);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_PointsPurchases_Users_UserId')
    ALTER TABLE [dbo].[PointsPurchases] WITH CHECK
        ADD CONSTRAINT [FK_PointsPurchases_Users_UserId]
        FOREIGN KEY ([UserId]) REFERENCES [dbo].[Users] ([Id]) ON DELETE CASCADE;
GO

/* =============================================================================
   Lookups. Id is the integer the application already stores.
   MERGE inserts missing rows and refreshes the label. Extra rows are kept.
   ============================================================================= */

IF OBJECT_ID(N'dbo.LookupCheckInTypes', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[LookupCheckInTypes]
    (
        [Id]   int          NOT NULL,
        [Name] nvarchar(32) NOT NULL,
        CONSTRAINT [PK_LookupCheckInTypes] PRIMARY KEY ([Id]),
        CONSTRAINT [UQ_LookupCheckInTypes_Name] UNIQUE ([Name])
    );
END
GO

MERGE [dbo].[LookupCheckInTypes] AS target
USING (VALUES
    (0, N'Action'),
    (1, N'Text'),
    (2, N'Image'),
    (3, N'Voice'),
    (4, N'Video')
) AS source ([Id], [Name])
ON target.[Id] = source.[Id]
WHEN MATCHED AND target.[Name] <> source.[Name] THEN
    UPDATE SET [Name] = source.[Name]
WHEN NOT MATCHED BY TARGET THEN
    INSERT ([Id], [Name]) VALUES (source.[Id], source.[Name]);
GO

IF OBJECT_ID(N'dbo.LookupReactionTypes', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[LookupReactionTypes]
    (
        [Id]   int          NOT NULL,
        [Name] nvarchar(32) NOT NULL,
        CONSTRAINT [PK_LookupReactionTypes] PRIMARY KEY ([Id]),
        CONSTRAINT [UQ_LookupReactionTypes_Name] UNIQUE ([Name])
    );
END
GO

MERGE [dbo].[LookupReactionTypes] AS target
USING (VALUES
    (0, N'Like'),
    (1, N'Dislike')
) AS source ([Id], [Name])
ON target.[Id] = source.[Id]
WHEN MATCHED AND target.[Name] <> source.[Name] THEN
    UPDATE SET [Name] = source.[Name]
WHEN NOT MATCHED BY TARGET THEN
    INSERT ([Id], [Name]) VALUES (source.[Id], source.[Name]);
GO

IF OBJECT_ID(N'dbo.LookupProtectionStatuses', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[LookupProtectionStatuses]
    (
        [Id]   int          NOT NULL,
        [Name] nvarchar(32) NOT NULL,
        CONSTRAINT [PK_LookupProtectionStatuses] PRIMARY KEY ([Id]),
        CONSTRAINT [UQ_LookupProtectionStatuses_Name] UNIQUE ([Name])
    );
END
GO

MERGE [dbo].[LookupProtectionStatuses] AS target
USING (VALUES
    (0, N'Pending'),
    (1, N'Used'),
    (2, N'Cancelled')
) AS source ([Id], [Name])
ON target.[Id] = source.[Id]
WHEN MATCHED AND target.[Name] <> source.[Name] THEN
    UPDATE SET [Name] = source.[Name]
WHEN NOT MATCHED BY TARGET THEN
    INSERT ([Id], [Name]) VALUES (source.[Id], source.[Name]);
GO

IF OBJECT_ID(N'dbo.LookupPointsTransactionReasons', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[LookupPointsTransactionReasons]
    (
        [Id]   int          NOT NULL,
        [Name] nvarchar(64) NOT NULL,
        CONSTRAINT [PK_LookupPointsTransactionReasons] PRIMARY KEY ([Id]),
        CONSTRAINT [UQ_LookupPointsTransactionReasons_Name] UNIQUE ([Name])
    );
END
GO

MERGE [dbo].[LookupPointsTransactionReasons] AS target
USING (VALUES
    (0,  N'StartingGrant'),
    (1,  N'CheckInReward'),
    (2,  N'ProtectionPurchase'),
    (3,  N'Restore'),
    (4,  N'Refund'),
    (5,  N'ReactionGiven'),
    (6,  N'ReactionReceivedLike'),
    (7,  N'ReactionReceivedDislike'),
    (8,  N'MissedDayRecovery'),
    (9,  N'Purchase'),
    (10, N'StreakCreation')
) AS source ([Id], [Name])
ON target.[Id] = source.[Id]
WHEN MATCHED AND target.[Name] <> source.[Name] THEN
    UPDATE SET [Name] = source.[Name]
WHEN NOT MATCHED BY TARGET THEN
    INSERT ([Id], [Name]) VALUES (source.[Id], source.[Name]);
GO

IF OBJECT_ID(N'dbo.LookupPointsPacks', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[LookupPointsPacks]
    (
        [Id]             nvarchar(40) NOT NULL,
        [Points]         int          NOT NULL,
        [PriceUsdCents]  int          NOT NULL,
        [Label]          nvarchar(60) NOT NULL,
        [IsPopular]      bit          NOT NULL,
        CONSTRAINT [PK_LookupPointsPacks] PRIMARY KEY ([Id])
    );
END
GO

MERGE [dbo].[LookupPointsPacks] AS target
USING (VALUES
    (N'pack_100',  100,  99,  N'Starter',       CAST(0 AS bit)),
    (N'pack_500',  500,  399, N'Most popular',  CAST(1 AS bit)),
    (N'pack_1500', 1500, 999, N'Best value',    CAST(0 AS bit))
) AS source ([Id], [Points], [PriceUsdCents], [Label], [IsPopular])
ON target.[Id] = source.[Id]
WHEN MATCHED AND (
        target.[Points] <> source.[Points]
     OR target.[PriceUsdCents] <> source.[PriceUsdCents]
     OR target.[Label] <> source.[Label]
     OR target.[IsPopular] <> source.[IsPopular]
) THEN
    UPDATE SET
        [Points] = source.[Points],
        [PriceUsdCents] = source.[PriceUsdCents],
        [Label] = source.[Label],
        [IsPopular] = source.[IsPopular]
WHEN NOT MATCHED BY TARGET THEN
    INSERT ([Id], [Points], [PriceUsdCents], [Label], [IsPopular])
    VALUES (source.[Id], source.[Points], source.[PriceUsdCents], source.[Label], source.[IsPopular]);
GO

/* =============================================================================
   EF Core history, so Database.Migrate() treats this schema as current.
   Migration id "InitDatabseTables" keeps the spelling used in the project.
   ============================================================================= */

IF OBJECT_ID(N'dbo.__EFMigrationsHistory', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[__EFMigrationsHistory]
    (
        [MigrationId]    nvarchar(150) NOT NULL,
        [ProductVersion] nvarchar(32)  NOT NULL,
        CONSTRAINT [PK___EFMigrationsHistory] PRIMARY KEY ([MigrationId])
    );
END
GO

MERGE [dbo].[__EFMigrationsHistory] AS target
USING (VALUES
    (N'20260505221429_InitDatabseTables', N'8.0.0'),
    (N'20260506153304_AddPointingTables', N'8.0.0'),
    (N'20260507133129_AddMediaTables',    N'8.0.0'),
    (N'20260605002857_newUpdates',        N'8.0.0')
) AS source ([MigrationId], [ProductVersion])
ON target.[MigrationId] = source.[MigrationId]
WHEN NOT MATCHED BY TARGET THEN
    INSERT ([MigrationId], [ProductVersion])
    VALUES (source.[MigrationId], source.[ProductVersion]);
GO

PRINT N'StreakPlatform setup finished.';
GO
