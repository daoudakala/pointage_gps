import { IsOptional, IsString, IsUUID, MinLength } from 'class-validator';

export class CreerSansTelephoneDto {
  @IsString()
  @MinLength(2)
  nom: string;

  @IsUUID()
  departementId: string;

  @IsUUID()
  congregationId: string;

  @IsOptional()
  @IsString()
  telephone?: string;

  @IsOptional()
  @IsString()
  email?: string;
}