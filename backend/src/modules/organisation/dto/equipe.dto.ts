import { IsString, IsUUID, IsOptional } from 'class-validator';

export class CreateEquipeDto {
  @IsString()
  nom: string;

  @IsUUID()
  departementId: string;
}

export class UpdateEquipeDto {
  @IsOptional()
  @IsString()
  nom?: string;

  @IsOptional()
  @IsUUID()
  departementId?: string;
}