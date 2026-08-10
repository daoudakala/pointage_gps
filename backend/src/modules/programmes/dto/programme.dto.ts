import { IsBoolean, IsEnum, IsInt, IsOptional, IsString, IsUUID, Matches, Max, Min, ValidateIf } from 'class-validator';
import { TypeProgramme } from '../entities/programme.entity';

const HEURE_REGEX = /^([01]\d|2[0-3]):[0-5]\d$/;

export class CreateProgrammeDto {
  @IsString()
  nom: string;

  @IsEnum(TypeProgramme)
  type: TypeProgramme;

  @ValidateIf((o) => o.type === TypeProgramme.FIXE)
  @IsInt()
  @Min(0)
  @Max(6)
  jourSemaine?: number;

  @ValidateIf((o) => o.type === TypeProgramme.SPECIAL)
  @IsString()
  date?: string;

  @Matches(HEURE_REGEX, { message: 'heureDebut doit être au format HH:MM' })
  heureDebut: string;

  @Matches(HEURE_REGEX, { message: 'heureFin doit être au format HH:MM' })
  heureFin: string;

  @IsUUID()
  zoneId: string;
}

export class UpdateProgrammeDto {
  @IsOptional()
  @IsString()
  nom?: string;

  @IsOptional()
  @Matches(HEURE_REGEX, { message: 'heureDebut doit être au format HH:MM' })
  heureDebut?: string;

  @IsOptional()
  @Matches(HEURE_REGEX, { message: 'heureFin doit être au format HH:MM' })
  heureFin?: string;

  @IsOptional()
  @IsUUID()
  zoneId?: string;

  @IsOptional()
  @IsBoolean()
  actif?: boolean;
}