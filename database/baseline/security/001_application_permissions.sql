IF NOT EXISTS(SELECT 1 FROM sys.server_principals WHERE name=N'$(AppUser)')
    THROW 52100,'El login de aplicación debe existir antes de instalar permisos.',1;
IF NOT EXISTS(SELECT 1 FROM sys.database_principals WHERE name=N'$(AppUser)')
    EXEC(N'CREATE USER [$(AppUser)] FOR LOGIN [$(AppUser)]');
GRANT CONNECT TO [$(AppUser)];
GRANT EXECUTE TO [$(AppUser)];
GRANT EXECUTE ON dbo.fn_diagramobjects TO public;
GRANT EXECUTE ON dbo.sp_alterdiagram TO public;
GRANT EXECUTE ON dbo.sp_creatediagram TO public;
GRANT EXECUTE ON dbo.sp_dropdiagram TO public;
GRANT EXECUTE ON dbo.sp_helpdiagramdefinition TO public;
GRANT EXECUTE ON dbo.sp_helpdiagrams TO public;
GRANT EXECUTE ON dbo.sp_renamediagram TO public;
DENY EXECUTE ON dbo.fn_diagramobjects TO guest;
DENY EXECUTE ON dbo.sp_alterdiagram TO guest;
DENY EXECUTE ON dbo.sp_creatediagram TO guest;
DENY EXECUTE ON dbo.sp_dropdiagram TO guest;
DENY EXECUTE ON dbo.sp_helpdiagramdefinition TO guest;
DENY EXECUTE ON dbo.sp_helpdiagrams TO guest;
DENY EXECUTE ON dbo.sp_renamediagram TO guest;
GO
