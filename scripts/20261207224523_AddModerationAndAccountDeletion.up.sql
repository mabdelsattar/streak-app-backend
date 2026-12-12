-- Migration: 20261207224523_AddModerationAndAccountDeletion (Up)
-- Single batch + XACT_ABORT: any error rolls back everything, including the history row.

SET XACT_ABORT ON;

BEGIN TRANSACTION;

ALTER TABLE [Streaks] ADD [IsHidden] bit NOT NULL DEFAULT CAST(0 AS bit);

ALTER TABLE [CheckIns] ADD [IsHidden] bit NOT NULL DEFAULT CAST(0 AS bit);

CREATE TABLE [ContentReports] (
    [Id] uniqueidentifier NOT NULL,
    [ReporterUserId] uniqueidentifier NOT NULL,
    [TargetType] int NOT NULL,
    [TargetId] uniqueidentifier NOT NULL,
    [ReportedUserId] uniqueidentifier NULL,
    [Reason] int NOT NULL,
    [Details] nvarchar(500) NULL,
    [Status] int NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    CONSTRAINT [PK_ContentReports] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_ContentReports_Users_ReporterUserId] FOREIGN KEY ([ReporterUserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
);

CREATE TABLE [UserBlocks] (
    [Id] uniqueidentifier NOT NULL,
    [BlockerUserId] uniqueidentifier NOT NULL,
    [BlockedUserId] uniqueidentifier NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    CONSTRAINT [PK_UserBlocks] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_UserBlocks_Users_BlockedUserId] FOREIGN KEY ([BlockedUserId]) REFERENCES [Users] ([Id]),
    CONSTRAINT [FK_UserBlocks_Users_BlockerUserId] FOREIGN KEY ([BlockerUserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
);

CREATE UNIQUE INDEX [IX_ContentReports_ReporterUserId_TargetType_TargetId] ON [ContentReports] ([ReporterUserId], [TargetType], [TargetId]);

CREATE INDEX [IX_ContentReports_Status_CreatedAt] ON [ContentReports] ([Status], [CreatedAt]);

CREATE INDEX [IX_ContentReports_TargetType_TargetId] ON [ContentReports] ([TargetType], [TargetId]);

CREATE INDEX [IX_UserBlocks_BlockedUserId] ON [UserBlocks] ([BlockedUserId]);

CREATE UNIQUE INDEX [IX_UserBlocks_BlockerUserId_BlockedUserId] ON [UserBlocks] ([BlockerUserId], [BlockedUserId]);

INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261207224523_AddModerationAndAccountDeletion', N'8.0.0');

COMMIT TRANSACTION;
