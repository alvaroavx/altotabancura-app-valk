SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =============================================
-- Author:		Alvax Vargas
-- Create date: 19/07/2019
-- Description:	Crea o modifica una Usuario
-- =============================================
CREATE PROCEDURE [dbo].[spIns_Usuario]
@IdUsuario INT,
@Nombres VARCHAR(50),
@Apellidos VARCHAR(50),
@Username VARCHAR(50),
@Rut VARCHAR(50),
@FechaNacimiento  VARCHAR(20),
@IdCarrera INT,
@IdSede INT,
@Password VARCHAR(200),
@IdTipoUsuario INT
AS
BEGIN
	SET NOCOUNT ON;
	-- SI ES CERO ENTONCES SE CREA
	IF @IdUsuario = 0
	BEGIN
		IF @IdTipoUsuario = 1
		BEGIN
			INSERT INTO [dbo].[Usuario]([Nombres],[Apellidos],[Username],[Password],[IdSede],[IdTipoUsuario],[Rut],[IdCarrera],[FechaNacimiento],[IdEstado])
			VALUES (@Nombres, 
					@Apellidos,
					dbo.Fn_RutToUsername(@Rut),
					dbo.Fn_RutToPass(@Rut),
					@IdSede,
					@IdTipoUsuario, -- Alumno
					dbo.Fn_FormatearRut(@Rut),
					@IdCarrera,
					@FechaNacimiento,
					1);
			RETURN SCOPE_IDENTITY();
		END
		IF @IdTipoUsuario = 2
		BEGIN
			INSERT INTO [dbo].[Usuario]([Nombres],[Apellidos],[Username],[Password],[IdSede],[IdTipoUsuario],[Rut],[IdCarrera],[FechaNacimiento],[IdEstado])
			VALUES (@Nombres, 
					@Apellidos,
					@Username,
					HASHBYTES('SHA1', @Password),
					@IdSede,
					@IdTipoUsuario, -- Docente
					'',
					@IdCarrera,
					'',
					1);
			RETURN SCOPE_IDENTITY();
		END
	END
	ELSE
	BEGIN
		IF @IdTipoUsuario = 1
		BEGIN
			UPDATE [dbo].[Usuario]
			SET [Nombres] = @Nombres, 
				[Apellidos] = @Apellidos, 
				[Rut] = dbo.Fn_FormatearRut(@Rut),
				[Username] = dbo.Fn_RutToUsername([Rut]),
				[Password] = dbo.Fn_RutToPass([Rut]),
				[FechaNacimiento] = @FechaNacimiento, 
				[IdCarrera] = @IdCarrera, 
				[IdSede] = @IdSede
			WHERE IdUsuario = @IdUsuario;
			RETURN @IdUsuario;
		END
		IF @IdTipoUsuario = 2
		BEGIN
			UPDATE [dbo].[Usuario]
			SET [Nombres] = @Nombres, 
				[Apellidos] = @Apellidos, 
				[Username] = @Username,
				[IdSede] = @IdSede
			WHERE IdUsuario = @IdUsuario;
			IF @Password <> ''
				UPDATE [dbo].[Usuario]
				SET [Password] = HASHBYTES('SHA1', @Password)
				WHERE IdUsuario = @IdUsuario;	
			RETURN @IdUsuario;
		END
	END

END

GO
