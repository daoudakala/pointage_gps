import { IsInt, IsOptional, IsString, Matches, Min } from 'class-validator';

const REGEX_HEURE = /^([01]\d|2[0-3]):([0-5]\d)(:([0-5]\d))?$/;

export class CreateDepartementDto {
  @IsString()
  nom: string;

  @Matches(REGEX_HEURE, { message: "Format attendu : HH:MM ou HH:MM:SS" })
  heureArriveePrevue: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  toleranceRetardMinutes?: number;
}

export class UpdateDepartementDto {
  @IsOptional()
  @IsString()
  nom?: string;

  @IsOptional()
  @Matches(REGEX_HEURE, { message: "Format attendu : HH:MM ou HH:MM:SS" })
  heureArriveePrevue?: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  toleranceRetardMinutes?: number;
}