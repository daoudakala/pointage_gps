import { IsDateString, IsEnum, IsOptional, IsString, MinLength } from 'class-validator';
import { TypeAbsence } from '../entities/demande.enums';

export class CreatePermissionDto {
  @IsEnum(TypeAbsence)
  type: TypeAbsence;

  @IsDateString()
  dateDebut: string;

  @IsDateString()
  dateFin: string;

  @IsString()
  @MinLength(5, { message: 'Le motif doit être renseigné (au moins 5 caractères)' })
  motif: string;

  @IsOptional()
  @IsString()
  pieceJustificativeUrl?: string;
}