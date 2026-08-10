import { IsBoolean, IsInt, IsLatitude, IsLongitude, IsOptional, IsString, IsUUID, Min } from 'class-validator';

export class CreateZoneDto {
  @IsString()
  nom: string;

  @IsOptional()
  @IsUUID()
  departementId?: string;

  @IsLatitude()
  latitude: number;

  @IsLongitude()
  longitude: number;

  @IsOptional()
  @IsInt()
  @Min(10)
  rayonMetres?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  tempsMinimumSecondes?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  precisionGpsMinimaleMetres?: number;

  @IsOptional()
  @IsString()
  horaireDebut?: string; // format HH:MM

  @IsOptional()
  @IsString()
  horaireFin?: string;
}

export class UpdateZoneDto {
  @IsOptional()
  @IsLatitude()
  latitude?: number;

  @IsOptional()
  @IsLongitude()
  longitude?: number;

  @IsOptional()
  @IsInt()
  @Min(10)
  rayonMetres?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  tempsMinimumSecondes?: number;

  @IsOptional()
  @IsString()
  horaireDebut?: string;

  @IsOptional()
  @IsString()
  horaireFin?: string;

  @IsOptional()
  @IsBoolean()
  actif?: boolean;
}