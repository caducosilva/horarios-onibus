# Horários Ônibus (SP & CE)

Aplicativo mobile multiplataforma (Flutter / Android) para consulta rápida e offline de horários, itinerários e linhas de ônibus municipais e metropolitanos de São Paulo, Mogi das Cruzes, Fortaleza e cidades do Ceará (Caucaia, Juazeiro do Norte, Sobral e Maracanaú).

---

## Recursos

- **Suporte Multi-Cidades:** Alternância rápida entre São Paulo (SPTrans), Mogi das Cruzes (SIM Mogi), Fortaleza (Etufor / Sindiônibus), Caucaia (Bora de Graça), Juazeiro do Norte (Cariri), Sobral (TranSol) e Maracanaú.
- **100% Offline:** Os horários e trajetos ficam salvos localmente no dispositivo para consulta mesmo sem sinal de internet no ponto.
- **Auto-Update e Notificação de Novas Versões:** O aplicativo verifica automaticamente novas versões no GitHub e permite atualização direta.
- **Atualização OTA de Horários:** Sincronização automática dos dados de horários via GitHub API sem necessidade de reinstalar o aplicativo.
- **Busca Instantânea:** Filtro por número de linha, nome, terminal, bairro ou sentido de ida e volta.

---

## Instalação e Download

Baixe o APK oficial na aba [Releases](https://github.com/caducosilva/horarios-onibus/releases).

---

## Estrutura do Projeto

| Pasta | Descrição |
|---|---|
| `app/` | Código fonte do aplicativo em Flutter / Dart |
| `app/assets/` | Base de dados offline em JSON (`schedules.json`) |
| `tools/` | Scripts de automação e consolidação de dados |

---

## Licença

MIT License — Desenvolvido para utilidade pública e mobilidade urbana.
