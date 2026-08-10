import { IsEmail, IsEnum, IsString, IsUUID, MinLength, ValidateIf } from 'class-validator';
import { GradeUtilisateur } from '../entities/user.entity';

export class RegisterDto {
  @IsString()
  @MinLength(2)
  nom: string;

  @ValidateIf((o) => !o.email)
  @IsString()
  telephone?: string;

  @ValidateIf((o) => !o.telephone)
  @IsEmail()
  email?: string;

  @IsString()
  @MinLength(8, { message: 'Le mot de passe doit contenir au moins 8 caractères' })
  motDePasse: string;

  @IsUUID()
  departementId: string;

  @IsEnum(GradeUtilisateur)
  grade: GradeUtilisateur;

  @IsUUID()
  congregationId: string;
}