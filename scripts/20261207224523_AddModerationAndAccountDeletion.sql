BEGIN TRANSACTION;
GO

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    ALTER TABLE [Streaks] ADD [IsHidden] bit NOT NULL DEFAULT CAST(0 AS bit);
END;
GO

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    ALTER TABLE [CheckIns] ADD [IsHidden] bit NOT NULL DEFAULT CAST(0 AS bit);
END;
GO

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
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
END;
GO

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    CREATE TABLE [UserBlocks] (
        [Id] uniqueidentifier NOT NULL,
        [BlockerUserId] uniqueidentifier NOT NULL,
        [BlockedUserId] uniqueidentifier NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_UserBlocks] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_UserBlocks_Users_BlockedUserId] FOREIGN KEY ([BlockedUserId]) REFERENCES [Users] ([Id]),
        CONSTRAINT [FK_UserBlocks_Users_BlockerUserId] FOREIGN KEY ([BlockerUserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
END;
GO

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    CREATE UNIQUE INDEX [IX_ContentReports_ReporterUserId_TargetType_TargetId] ON [ContentReports] ([ReporterUserId], [TargetType], [TargetId]);
END;
GO

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    CREATE INDEX [IX_ContentReports_Status_CreatedAt] ON [ContentReports] ([Status], [CreatedAt]);
END;
GO

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    CREATE INDEX [IX_ContentReports_TargetType_TargetId] ON [ContentReports] ([TargetType], [TargetId]);
END;
GO

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    CREATE INDEX [IX_UserBlocks_BlockedUserId] ON [UserBlocks] ([BlockedUserId]);
END;
GO

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    CREATE UNIQUE INDEX [IX_UserBlocks_BlockerUserId_BlockedUserId] ON [UserBlocks] ([BlockerUserId], [BlockedUserId]);
END;
GO

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261207224523_AddModerationAndAccountDeletion', N'8.0.0');
END;
GO

COMMIT;
GO

