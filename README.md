# mogi-onibus

Aplicativo mobile e utilitário de consulta de horários e itinerários dos ônibus municipais de Mogi das Cruzes.

---

## O problema

1. **O que é:** O **mogi-onibus** é uma aplicação focada no transporte público municipal de Mogi das Cruzes.
2. **Qual necessidade ataca:** Facilita a consulta dos horários das linhas de ônibus da cidade sem depender do site oficial.
3. **Por que existe:** Consultar horários em tabelas PDF da prefeitura é demorado e pouco prático no celular.
4. **Qual o objetivo:** Disponibilizar a tabela de horários atualizada com busca rápida por linha e bairro.

---

## Recursos

- ✅ **Busca Rápida por Linha:** Localize os horários digitando o número ou nome da linha.
- ✅ **Tabelas Offline:** Funciona mesmo sem conexão com a internet após o primeiro acesso.
- ✅ **Itinerário Completo:** Exibe os principais pontos de passagem do trajeto.

---

## Instalação

### Pré-requisitos
- Android Studio ou Flutter SDK

### Compilação
```bash
git clone https://github.com/caducosilva/mogi-onibus.git
cd mogi-onibus
```

---

## Como usar

Abra a aplicação e digite o número da linha desejada (ex: `E103`).

---

## Configuração

| Pasta | Função |
|---|---|
| `app` | Código fonte da aplicação principal |
| `tools` | Scripts de extração dos horários oficiais |

---

## Detalhes técnicos relevantes

- **Arquitetura:** Dados estruturados em JSON para consulta offline instantânea.

---

## Testes

Executar suíte de testes:
```bash
cd app && ./gradlew test
```

---

## Problemas comuns

| Mensagem de erro | Causa provável | Solução |
|---|---|---|
| `Tabela desatualizada` | Alteração de horário recente pela prefeitura | Execute o script de atualização em `tools` para sincronizar os dados |

---

## Apoie o projeto

Se este projeto te ajudou, considere fazer uma doação via PIX:

```
f74458dc-2a36-49bd-9250-1cef4365ebb8
```

---

## Licença

[MIT](LICENSE) — Carlos Eduardo
