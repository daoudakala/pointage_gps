import { IsDateString, IsEnum, IsOptional, IsString } from 'class-validator';
import { TypeAbsence } from '../entities/demande.enums';

export class CreateAbsenceDto {
  @IsEnum(TypeAbsence)
  type: TypeAbsence;

  @IsDateString()
  dateDebut: string;

  @IsDateString()
  dateFin: string;

  @IsOptional()
  @IsString()
  motif?: string;
}