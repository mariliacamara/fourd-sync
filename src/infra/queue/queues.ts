export const QUEUES = {
  // Leitura e aplicação de arquivos do 4DCare e de fornecedores.
  IMPORTS: 'imports',
  // Escritas no WooCommerce (stock, preço, estado, publicação).
  WOO_SYNC: 'woo-sync',
  // Eventos recebidos dos webhooks do WooCommerce.
  WEBHOOKS: 'webhooks',
  // Reconciliação diária, limpeza de histórico e tarefas agendadas.
  MAINTENANCE: 'maintenance'
} as const

export type QueueName = (typeof QUEUES)[keyof typeof QUEUES]

export const QUEUE_NAMES: QueueName[] = Object.values(QUEUES)
