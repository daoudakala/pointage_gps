import { IsOptional, IsString, MinLength } from 'class-validator';

export class CorrigerPresenceDto {
  @IsOptional()
  @IsString()
  heureArrivee?: string; // ISO 8601

  @IsOptional()
  @IsString()
  heureDepart?: string; // ISO 8601

  @IsString()
  @MinLength(5, { message: 'Le motif doit être renseigné (au moins 5 caractères)' })
  motif: string;
}
