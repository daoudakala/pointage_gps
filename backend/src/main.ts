import { NestFactory } from '@nestjs/core';
import { ValidationPipe } from '@nestjs/common';
import { AppModule } from './app.module';

async function bootstrap() {
  const app = await NestFactory.create(AppModule);

  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true, // supprime les champs non déclarés dans les DTO
      forbidNonWhitelisted: true, // rejette la requête si un champ inconnu est présent
      transform: true,
    }),
  );

  app.enableCors(); // à restreindre à l'origine de l'app mobile en production

  const port = process.env.PORT ?? 3000;
  await app.listen(port);
  console.log(`Backend démarré sur http://localhost:${port}`);
}
bootstrap();
