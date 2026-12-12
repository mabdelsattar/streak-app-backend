BEGIN TRANSACTION;
GO

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    DROP TABLE [ContentReports];
END;
GO

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    DROP TABLE [UserBlocks];
END;
GO

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    DECLARE @var0 sysname;
    SELECT @var0 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Streaks]') AND [c].[name] = N'IsHidden');
    IF @var0 IS NOT NULL EXEC(N'ALTER TABLE [Streaks] DROP CONSTRAINT [' + @var0 + '];');
    ALTER TABLE [Streaks] DROP COLUMN [IsHidden];
END;
GO

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    DECLARE @var1 sysname;
    SELECT @var1 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[CheckIns]') AND [c].[name] = N'IsHidden');
    IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [CheckIns] DROP CONSTRAINT [' + @var1 + '];');
    ALTER TABLE [CheckIns] DROP COLUMN [IsHidden];
END;
GO

IF EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion'
)
BEGIN
    DELETE FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261207224523_AddModerationAndAccountDeletion';
END;
GO

COMMIT;
GO

