import { IsString, IsUUID, Matches } from 'class-validator';

export class SaisieManuelleDto {
  @IsUUID()
  userId: string;

  @IsUUID()
  programmeId: string;

  @IsString()
  date: string;

  @Matches(/^([01]\d|2[0-3]):[0-5]\d$/, { message: 'heure doit être au format HH:MM' })
  heure: string;
}