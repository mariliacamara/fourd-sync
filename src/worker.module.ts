import { Module } from '@nestjs/common'

import { CoreModule } from './core.module'

// Processo de filas (APP_ROLE=worker). Os processadores de cada fila
// entram aqui nos próximos PRs.
@Module({
  imports: [CoreModule]
})
export class WorkerModule {}
