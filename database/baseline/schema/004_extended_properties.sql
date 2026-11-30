EXEC sys.sp_addextendedproperty @name=N'microsoft_database_tools_support',@value=1,
    @level0type=N'SCHEMA',@level0name=N'dbo',@level1type=N'TABLE',@level1name=N'sysdiagrams';
GO
EXEC sys.sp_addextendedproperty @name=N'microsoft_database_tools_support',@value=1,
    @level0type=N'SCHEMA',@level0name=N'dbo',@level1type=N'PROCEDURE',@level1name=N'sp_upgraddiagrams';
GO
EXEC sys.sp_addextendedproperty @name=N'microsoft_database_tools_support',@value=1,
    @level0type=N'SCHEMA',@level0name=N'dbo',@level1type=N'PROCEDURE',@level1name=N'sp_helpdiagrams';
GO
EXEC sys.sp_addextendedproperty @name=N'microsoft_database_tools_support',@value=1,
    @level0type=N'SCHEMA',@level0name=N'dbo',@level1type=N'PROCEDURE',@level1name=N'sp_helpdiagramdefinition';
GO
EXEC sys.sp_addextendedproperty @name=N'microsoft_database_tools_support',@value=1,
    @level0type=N'SCHEMA',@level0name=N'dbo',@level1type=N'PROCEDURE',@level1name=N'sp_creatediagram';
GO
EXEC sys.sp_addextendedproperty @name=N'microsoft_database_tools_support',@value=1,
    @level0type=N'SCHEMA',@level0name=N'dbo',@level1type=N'PROCEDURE',@level1name=N'sp_renamediagram';
GO
EXEC sys.sp_addextendedproperty @name=N'microsoft_database_tools_support',@value=1,
    @level0type=N'SCHEMA',@level0name=N'dbo',@level1type=N'PROCEDURE',@level1name=N'sp_alterdiagram';
GO
EXEC sys.sp_addextendedproperty @name=N'microsoft_database_tools_support',@value=1,
    @level0type=N'SCHEMA',@level0name=N'dbo',@level1type=N'PROCEDURE',@level1name=N'sp_dropdiagram';
GO
EXEC sys.sp_addextendedproperty @name=N'microsoft_database_tools_support',@value=1,
    @level0type=N'SCHEMA',@level0name=N'dbo',@level1type=N'FUNCTION',@level1name=N'fn_diagramobjects';
GO
