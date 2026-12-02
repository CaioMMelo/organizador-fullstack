# PRD — Integração IA (Gemini) & Importação Rápida no `organize-se`

## 1. Contexto e Objetivo
O **organize-se** será utilizado por dois estudantes (modo dupla/compartilhado) para acompanhar o progresso semanal de estudos, entregáveis técnicos e posts de portfólio rumo ao programa de **Embaixadores Estudantis do Google**.

O objetivo desta entrega é eliminar o cadastro manual repetitivo de tarefas em duas fases incrementais:
1. **Fase 1 (Quick Win / Imediata):** Importação em lote via **JSON** para trazer cronogramas prontos diretamente para o app.
2. **Fase 2 (Core Feature / Portfólio Google):** Assistente nativo integrado ao app usando a **API do Google Gemini (`google-genai`) com Function Calling**, permitindo criar, atualizar e consultar tarefas por linguagem natural.

---

## 2. Usuários e Perfis
- **Usuário A e Usuário B (Dupla de Estudos):** Cada pessoa possui suas próprias tarefas, mas ambos podem visualizar o progresso geral (percentual concluído por semana, streak ou status das entregas) para manter responsabilidade mútua (*accountability*).

---

## 3. Escopo Funcional

### Fase 1 — Importação Rápida via JSON (Prioridade Máxima)
Permitir colar um bloco JSON padronizado no front-end e persistir múltiplas tarefas de uma só vez no banco de dados.

- **RF1.1 — Endpoint de Importação:** Criar rota `POST /api/tasks/import` no back-end.
- **RF1.2 — Validação de Schema:** Validar os campos obrigatórios antes de gravar. Em caso de erro de formatação, retornar mensagem clara indicando o item inválido sem corromper o banco (transação atômica).
- **RF1.3 — Interface de Importação:** Adicionar um botão **"Importar JSON"** no front-end que abre um modal com `<textarea>`, validação visual prévia (preview de quantas tarefas serão criadas) e botão de confirmação.

#### Contrato JSON Padrão (Fase 1)
```json
{
  "owner": "caio",
  "plan_name": "Plano Embaixador Google - Mês 1",
  "tasks": [
    {
      "title": "Concluir módulo Introduction to Generative AI",
      "description": "Google Cloud Skills Boost - gerar badge oficial",
      "week": 1,
      "category": "estudo",
      "status": "pending",
      "due_date": "2026-12-08"
    }
  ]
}
```
