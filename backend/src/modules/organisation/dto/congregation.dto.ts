import { IsString, IsOptional } from 'class-validator';

export class CreateCongregationDto {
  @IsString()
  nom: string;
}

export class UpdateCongregationDto {
  @IsOptional()
  @IsString()
  nom?: string;
}