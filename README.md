# Horários Ônibus

Aplicativo Android (Flutter) com os horários de ônibus de **Mogi das Cruzes** e **São Carlos**, em São Paulo.

| Cidade | Fonte | Sem internet |
|---|---|---|
| Mogi das Cruzes | Portal de mobilidade da Prefeitura, 83 linhas | Sim, os horários ficam no aparelho |
| São Carlos | Portal oficial da concessionária SOU, aberto dentro do app | Não |

## O que o app faz

- Mostra o próximo ônibus de cada linha e quantos minutos faltam.
- Escolhe sozinho a tabela do dia (útil, sábado, domingo ou feriado) e trata a madrugada como parte do dia anterior.
- Guarda as suas linhas no topo com um toque na estrela.
- Informa por onde passa o ônibus quando o trajeto muda de um horário para outro.
- Atualiza os horários sozinho a partir deste repositório.

## Instalação

Baixe o APK em [Releases](https://github.com/caducosilva/horarios-onibus/releases/latest). A versão 2.0.0 instala como um aplicativo novo; a 1.x pode ser removida.

## Pastas

| Pasta | Conteúdo |
|---|---|
| `app/` | Código do aplicativo |
| `app/assets/schedules.json` | Horários de Mogi das Cruzes |
| `tools/scrape.py` | Atualiza o `schedules.json` a partir do site da Prefeitura |

## Atualizar os horários

```bash
python tools/scrape.py
```

Depois do commit na `main`, os aplicativos instalados recebem os horários novos na próxima abertura.

Licença MIT.
