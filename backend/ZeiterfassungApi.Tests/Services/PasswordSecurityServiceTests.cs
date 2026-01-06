using ZeiterfassungApi.Models;
using ZeiterfassungApi.Services;

namespace ZeiterfassungApi.Tests.Services;

/// <summary>
/// Unit tests für den PasswordSecurityService
/// Tests für Passwort-Hashing, Verifikation und Passwort-Stärke-Validierung
/// </summary>
public class PasswordSecurityServiceTests
{
    #region HashPassword Tests

    [Fact]
    public void HashPassword_WithValidPassword_ShouldReturnHashedPassword()
    {
        // Arrange
        var password = "SecurePassword123!";

        // Act
        var hashedPassword = PasswordSecurityService.HashPassword(password);

        // Assert
        hashedPassword.Should().NotBeNullOrEmpty();
        hashedPassword.Should().NotBe(password);
        hashedPassword.Should().StartWith("$2a$"); // BCrypt hash format
    }

    [Fact]
    public void HashPassword_WithSamePassword_ShouldReturnDifferentHashes()
    {
        // Arrange
        var password = "SecurePassword123!";

        // Act
        var hash1 = PasswordSecurityService.HashPassword(password);
        var hash2 = PasswordSecurityService.HashPassword(password);

        // Assert
        hash1.Should().NotBe(hash2); // BCrypt uses different salts
        hash1.Should().NotBeNullOrEmpty();
        hash2.Should().NotBeNullOrEmpty();
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    [InlineData(null)]
    public void HashPassword_WithInvalidPassword_ShouldThrowArgumentException(string password)
    {
        // Act & Assert
        FluentActions.Invoking(() => PasswordSecurityService.HashPassword(password))
            .Should().Throw<ArgumentException>()
            .WithMessage("Passwort darf nicht leer sein*");
    }

    #endregion

    #region VerifyPassword Tests

    [Fact]
    public void VerifyPassword_WithCorrectPassword_ShouldReturnTrue()
    {
        // Arrange
        var password = "SecurePassword123!";
        var hashedPassword = PasswordSecurityService.HashPassword(password);

        // Act
        var result = PasswordSecurityService.VerifyPassword(password, hashedPassword);

        // Assert
        result.Should().BeTrue();
    }

    [Fact]
    public void VerifyPassword_WithIncorrectPassword_ShouldReturnFalse()
    {
        // Arrange
        var correctPassword = "SecurePassword123!";
        var wrongPassword = "WrongPassword123!";
        var hashedPassword = PasswordSecurityService.HashPassword(correctPassword);

        // Act
        var result = PasswordSecurityService.VerifyPassword(wrongPassword, hashedPassword);

        // Assert
        result.Should().BeFalse();
    }

    [Theory]
    [InlineData("", "validhash")]
    [InlineData("   ", "validhash")]
    [InlineData(null, "validhash")]
    [InlineData("validpassword", "")]
    [InlineData("validpassword", "   ")]
    [InlineData("validpassword", null)]
    [InlineData("", "")]
    [InlineData(null, null)]
    public void VerifyPassword_WithInvalidInput_ShouldReturnFalse(string password, string hash)
    {
        // Act
        var result = PasswordSecurityService.VerifyPassword(password, hash);

        // Assert
        result.Should().BeFalse();
    }

    [Fact]
    public void VerifyPassword_WithInvalidHash_ShouldReturnFalse()
    {
        // Arrange
        var password = "SecurePassword123!";
        var invalidHash = "invalidhashformat";

        // Act
        var result = PasswordSecurityService.VerifyPassword(password, invalidHash);

        // Assert
        result.Should().BeFalse();
    }

    #endregion

    #region ValidatePasswordStrength Tests

    [Fact]
    public void ValidatePasswordStrength_WithStrongPassword_ShouldReturnValid()
    {
        // Arrange
        var strongPassword = "SecurePassword123!";

        // Act
        var result = PasswordSecurityService.ValidatePasswordStrength(strongPassword);

        // Assert
        result.Should().NotBeNull();
        result.IsValid.Should().BeTrue();
        result.Errors.Should().BeEmpty();
        result.Warnings.Should().BeEmpty();
    }

    [Fact]
    public void ValidatePasswordStrength_WithPasswordWithoutSpecialChar_ShouldReturnValidWithWarning()
    {
        // Arrange
        var passwordWithoutSpecial = "SecurePassword123";

        // Act
        var result = PasswordSecurityService.ValidatePasswordStrength(passwordWithoutSpecial);

        // Assert
        result.Should().NotBeNull();
        result.IsValid.Should().BeTrue();
        result.Errors.Should().BeEmpty();
        result.Warnings.Should().HaveCount(1);
        result.Warnings[0].Should().Contain("Sonderzeichen");
    }

    [Fact]
    public void ValidatePasswordStrength_WithTooShortPassword_ShouldReturnInvalid()
    {
        // Arrange
        var shortPassword = "Short1!";

        // Act
        var result = PasswordSecurityService.ValidatePasswordStrength(shortPassword);

        // Assert
        result.Should().NotBeNull();
        result.IsValid.Should().BeFalse();
        result.Errors.Should().Contain("Passwort muss mindestens 8 Zeichen lang sein");
    }

    [Fact]
    public void ValidatePasswordStrength_WithoutUppercase_ShouldReturnInvalid()
    {
        // Arrange
        var passwordWithoutUpper = "securepassword123!";

        // Act
        var result = PasswordSecurityService.ValidatePasswordStrength(passwordWithoutUpper);

        // Assert
        result.Should().NotBeNull();
        result.IsValid.Should().BeFalse();
        result.Errors.Should().Contain("Passwort muss mindestens einen Großbuchstaben enthalten");
    }

    [Fact]
    public void ValidatePasswordStrength_WithoutLowercase_ShouldReturnInvalid()
    {
        // Arrange
        var passwordWithoutLower = "SECUREPASSWORD123!";

        // Act
        var result = PasswordSecurityService.ValidatePasswordStrength(passwordWithoutLower);

        // Assert
        result.Should().NotBeNull();
        result.IsValid.Should().BeFalse();
        result.Errors.Should().Contain("Passwort muss mindestens einen Kleinbuchstaben enthalten");
    }

    [Fact]
    public void ValidatePasswordStrength_WithoutNumbers_ShouldReturnInvalid()
    {
        // Arrange
        var passwordWithoutNumbers = "SecurePassword!";

        // Act
        var result = PasswordSecurityService.ValidatePasswordStrength(passwordWithoutNumbers);

        // Assert
        result.Should().NotBeNull();
        result.IsValid.Should().BeFalse();
        result.Errors.Should().Contain("Passwort muss mindestens eine Zahl enthalten");
    }

    [Fact]
    public void ValidatePasswordStrength_WithTooLongPassword_ShouldReturnInvalid()
    {
        // Arrange
        var tooLongPassword = new string('A', 129) + "1!"; // 131 characters

        // Act
        var result = PasswordSecurityService.ValidatePasswordStrength(tooLongPassword);

        // Assert
        result.Should().NotBeNull();
        result.IsValid.Should().BeFalse();
        result.Errors.Should().Contain("Passwort darf nicht länger als 128 Zeichen sein");
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    [InlineData(null)]
    public void ValidatePasswordStrength_WithEmptyPassword_ShouldReturnInvalid(string password)
    {
        // Act
        var result = PasswordSecurityService.ValidatePasswordStrength(password);

        // Assert
        result.Should().NotBeNull();
        result.IsValid.Should().BeFalse();
        result.Errors.Should().Contain("Passwort darf nicht leer sein");
    }

    [Fact]
    public void ValidatePasswordStrength_WithMultipleErrors_ShouldReturnAllErrors()
    {
        // Arrange
        var weakPassword = "weak"; // Zu kurz, keine Großbuchstaben, keine Zahlen

        // Act
        var result = PasswordSecurityService.ValidatePasswordStrength(weakPassword);

        // Assert
        result.Should().NotBeNull();
        result.IsValid.Should().BeFalse();
        result.Errors.Should().HaveCountGreaterThan(1);
        result.Errors.Should().Contain("Passwort muss mindestens 8 Zeichen lang sein");
        result.Errors.Should().Contain("Passwort muss mindestens einen Großbuchstaben enthalten");
        result.Errors.Should().Contain("Passwort muss mindestens eine Zahl enthalten");
    }

    [Fact]
    public void ValidatePasswordStrength_ErrorMessage_ShouldCombineAllErrors()
    {
        // Arrange
        var weakPassword = "weak";

        // Act
        var result = PasswordSecurityService.ValidatePasswordStrength(weakPassword);

        // Assert
        result.ErrorMessage.Should().NotBeNullOrEmpty();
        result.ErrorMessage.Should().Contain(";"); // Multiple errors separated by semicolon
    }

    #endregion

    #region GenerateTemporaryPassword Tests

    [Fact]
    public void GenerateTemporaryPassword_ShouldReturnValidPassword()
    {
        // Act
        var tempPassword = PasswordSecurityService.GenerateTemporaryPassword();

        // Assert
        tempPassword.Should().NotBeNullOrEmpty();
        tempPassword.Length.Should().Be(12);
        
        // Verify it meets strength requirements
        var validation = PasswordSecurityService.ValidatePasswordStrength(tempPassword);
        validation.IsValid.Should().BeTrue();
    }

    [Fact]
    public void GenerateTemporaryPassword_ShouldReturnDifferentPasswords()
    {
        // Act
        var password1 = PasswordSecurityService.GenerateTemporaryPassword();
        var password2 = PasswordSecurityService.GenerateTemporaryPassword();

        // Assert
        password1.Should().NotBe(password2);
        password1.Should().NotBeNullOrEmpty();
        password2.Should().NotBeNullOrEmpty();
    }

    [Fact]
    public void GenerateTemporaryPassword_MultipleGenerations_ShouldAllBeValid()
    {
        // Act & Assert
        for (int i = 0; i < 10; i++)
        {
            var tempPassword = PasswordSecurityService.GenerateTemporaryPassword();
            tempPassword.Should().NotBeNullOrEmpty();
            tempPassword.Length.Should().Be(12);
            
            var validation = PasswordSecurityService.ValidatePasswordStrength(tempPassword);
            validation.IsValid.Should().BeTrue($"Generated password '{tempPassword}' should be valid");
        }
    }

    #endregion

    #region GenerateSecureTemporaryPassword Tests

    [Fact]
    public void GenerateSecureTemporaryPassword_ShouldReturnValidPassword()
    {
        // Act
        var tempPassword = PasswordSecurityService.GenerateSecureTemporaryPassword();

        // Assert
        tempPassword.Should().NotBeNullOrEmpty();
        tempPassword.Length.Should().Be(12);
        
        // Verify it meets all strength requirements
        var validation = PasswordSecurityService.ValidatePasswordStrength(tempPassword);
        validation.IsValid.Should().BeTrue();
        validation.Errors.Should().BeEmpty();
    }

    [Fact]
    public void GenerateSecureTemporaryPassword_ShouldContainAllCharacterTypes()
    {
        // Act
        var tempPassword = PasswordSecurityService.GenerateSecureTemporaryPassword();

        // Assert
        tempPassword.Should().MatchRegex(@"[A-Z]", "should contain uppercase letters");
        tempPassword.Should().MatchRegex(@"[a-z]", "should contain lowercase letters");
        tempPassword.Should().MatchRegex(@"[0-9]", "should contain numbers");
        tempPassword.Should().MatchRegex(@"[!@#$%&*]", "should contain special characters");
    }

    [Fact]
    public void GenerateSecureTemporaryPassword_ShouldReturnDifferentPasswords()
    {
        // Act
        var password1 = PasswordSecurityService.GenerateSecureTemporaryPassword();
        var password2 = PasswordSecurityService.GenerateSecureTemporaryPassword();

        // Assert
        password1.Should().NotBe(password2);
        password1.Should().NotBeNullOrEmpty();
        password2.Should().NotBeNullOrEmpty();
    }

    #endregion

    #region IsPasswordResetRequired Tests

    [Fact]
    public void IsPasswordResetRequired_WithNullUser_ShouldReturnFalse()
    {
        // Act
        var result = PasswordSecurityService.IsPasswordResetRequired(null);

        // Assert
        result.Should().BeFalse();
    }

    [Fact]
    public void IsPasswordResetRequired_WithPasswordResetRequiredTrue_ShouldReturnTrue()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "John",
            LastName = "Doe",
            PasswordResetRequired = true
        };

        // Act
        var result = PasswordSecurityService.IsPasswordResetRequired(user);

        // Assert
        result.Should().BeTrue();
    }

    [Fact]
    public void IsPasswordResetRequired_WithPasswordResetRequiredFalse_ShouldReturnFalse()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "John",
            LastName = "Doe",
            PasswordResetRequired = false,
            PasswordResetAt = DateTime.UtcNow.AddDays(-30)
        };

        // Act
        var result = PasswordSecurityService.IsPasswordResetRequired(user);

        // Assert
        result.Should().BeFalse();
    }

    [Fact]
    public void IsPasswordResetRequired_WithOldPassword_ShouldReturnTrue()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "John",
            LastName = "Doe",
            PasswordResetRequired = false,
            PasswordResetAt = DateTime.UtcNow.AddDays(-91) // Older than 90 days
        };

        // Act
        var result = PasswordSecurityService.IsPasswordResetRequired(user);

        // Assert
        result.Should().BeTrue();
    }

    [Fact]
    public void IsPasswordResetRequired_WithRecentPassword_ShouldReturnFalse()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "John",
            LastName = "Doe",
            PasswordResetRequired = false,
            PasswordResetAt = DateTime.UtcNow.AddDays(-30) // Less than 90 days
        };

        // Act
        var result = PasswordSecurityService.IsPasswordResetRequired(user);

        // Assert
        result.Should().BeFalse();
    }

    [Fact]
    public void IsPasswordResetRequired_WithNullPasswordResetAt_ShouldReturnFalse()
    {
        // Arrange
        var user = new User
        {
            Id = Guid.NewGuid().ToString(),
            FirstName = "John",
            LastName = "Doe",
            PasswordResetRequired = false,
            PasswordResetAt = null
        };

        // Act
        var result = PasswordSecurityService.IsPasswordResetRequired(user);

        // Assert
        result.Should().BeFalse();
    }

    #endregion

    #region PasswordValidationResult Tests

    [Fact]
    public void PasswordValidationResult_DefaultConstructor_ShouldInitializeCorrectly()
    {
        // Act
        var result = new PasswordValidationResult();

        // Assert
        result.IsValid.Should().BeTrue();
        result.Errors.Should().NotBeNull().And.BeEmpty();
        result.Warnings.Should().NotBeNull().And.BeEmpty();
        result.ErrorMessage.Should().BeEmpty();
        result.WarningMessage.Should().BeEmpty();
    }

    [Fact]
    public void PasswordValidationResult_WithErrors_ShouldCombineErrorMessages()
    {
        // Arrange
        var result = new PasswordValidationResult();
        result.IsValid = false;
        result.Errors.Add("Error 1");
        result.Errors.Add("Error 2");

        // Act
        var errorMessage = result.ErrorMessage;

        // Assert
        errorMessage.Should().Be("Error 1; Error 2");
    }

    [Fact]
    public void PasswordValidationResult_WithWarnings_ShouldCombineWarningMessages()
    {
        // Arrange
        var result = new PasswordValidationResult();
        result.Warnings.Add("Warning 1");
        result.Warnings.Add("Warning 2");

        // Act
        var warningMessage = result.WarningMessage;

        // Assert
        warningMessage.Should().Be("Warning 1; Warning 2");
    }

    #endregion

    #region Integration Tests

    [Fact]
    public void PasswordHashingAndVerification_IntegrationTest_ShouldWorkCorrectly()
    {
        // Arrange
        var originalPassword = "SecurePassword123!";

        // Act - Hash the password
        var hashedPassword = PasswordSecurityService.HashPassword(originalPassword);

        // Act - Verify correct password
        var correctVerification = PasswordSecurityService.VerifyPassword(originalPassword, hashedPassword);

        // Act - Verify incorrect password
        var incorrectVerification = PasswordSecurityService.VerifyPassword("WrongPassword123!", hashedPassword);

        // Assert
        hashedPassword.Should().NotBeNullOrEmpty();
        hashedPassword.Should().NotBe(originalPassword);
        correctVerification.Should().BeTrue();
        incorrectVerification.Should().BeFalse();
    }

    [Fact]
    public void TemporaryPasswordGeneration_IntegrationTest_ShouldCreateUsablePassword()
    {
        // Act - Generate temporary password
        var tempPassword = PasswordSecurityService.GenerateTemporaryPassword();

        // Act - Validate the generated password
        var validation = PasswordSecurityService.ValidatePasswordStrength(tempPassword);

        // Act - Hash and verify the password
        var hashedPassword = PasswordSecurityService.HashPassword(tempPassword);
        var verification = PasswordSecurityService.VerifyPassword(tempPassword, hashedPassword);

        // Assert
        tempPassword.Should().NotBeNullOrEmpty();
        validation.IsValid.Should().BeTrue();
        hashedPassword.Should().NotBeNullOrEmpty();
        verification.Should().BeTrue();
    }

    #endregion
}
