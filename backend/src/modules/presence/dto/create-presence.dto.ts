import { IsBoolean, IsInt, IsLatitude, IsLongitude, IsNumber, IsOptional, IsString, IsUUID, Max, Min } from 'class-validator';

export class CreatePresenceDto {
  // Généré côté mobile — voir le commentaire sur l'entité Presence
  @IsUUID()
  clientEventId: string;

  @IsUUID()
  zoneId: string;

  @IsLatitude()
  latitude: number;

  @IsLongitude()
  longitude: number;

  @IsOptional()
  @IsNumber()
  @Min(0)
  precisionGpsMetres?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(100)
  batteriePourcentage?: number;

  @IsOptional()
  @IsString()
  versionApp?: string;

  // Renseigné par le natif au moment de l'événement (mock location provider / vérifications iOS)
  @IsOptional()
  @IsBoolean()
  positionSimulee?: boolean;

  // Horodatage local de l'événement, capturé par le mobile (pas par le serveur)
  @IsString()
  horodatageLocal: string; // ISO 8601
}