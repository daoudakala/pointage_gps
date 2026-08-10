import { IsString } from 'class-validator';

export class LoginDto {
  // Accepte téléphone ou email — la résolution se fait dans le service
  @IsString()
  identifiant: string;

  @IsString()
  motDePasse: string;
}
