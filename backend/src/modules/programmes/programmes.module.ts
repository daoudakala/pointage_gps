import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';

import { ProgrammesController } from './programmes.controller';
import { ProgrammesService } from './programmes.service';
import { Programme } from './entities/programme.entity';

@Module({
  imports: [TypeOrmModule.forFeature([Programme])],
  controllers: [ProgrammesController],
  providers: [ProgrammesService],
  exports: [ProgrammesService],
})
export class ProgrammesModule {}