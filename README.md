![Horários de Ônibus](documentacao/imagens/capa.png)

# Horários de Ônibus

Aplicativo Android (Flutter) com os horários de ônibus de **Mogi das Cruzes** e **São Carlos**, em São Paulo.

| Cidade | Fonte | Sem internet |
| :-- |---| :-- |
| Mogi das Cruzes | Portal de mobilidade da Prefeitura, 83 linhas | Sim, os horários ficam no aparelho |
| São Carlos | Portal oficial da concessionária SOU, aberto dentro do app | Não |

### [Baixar o aplicativo](https://github.com/caducosilva/horarios-onibus/releases/latest)

<p>
  <img src="documentacao/imagens/tela-1.png" width="250" alt="Linhas de Mogi das Cruzes">
  <img src="documentacao/imagens/tela-2.png" width="250" alt="Horários da linha">
</p>

## O que o app faz

- Mostra o próximo ônibus de cada linha e quantos minutos faltam.
- Escolhe sozinho a tabela do dia (útil, sábado, domingo ou feriado) e trata a madrugada como parte do dia anterior.
- Guarda as suas linhas no topo com um toque na estrela.
- Informa por onde passa o ônibus quando o trajeto muda de um horário para outro.
- Atualiza os horários sozinho a partir deste repositório.

## Instalar

Baixe o APK em [Releases](https://github.com/caducosilva/horarios-onibus/releases/latest). A versão 2.0.0 instala como um aplicativo novo; a 1.x pode ser removida.

## Pastas

| Pasta | Conteúdo |
| :-- |---|
| `app/` | Código do aplicativo |
| `app/assets/schedules.json` | Horários de Mogi das Cruzes |
| `tools/scrape.py` | Atualiza o `schedules.json` a partir do site da Prefeitura |

## Atualizar os horários

```bash
python tools/scrape.py
```

Depois do commit na `main`, os aplicativos instalados recebem os horários novos na próxima abertura.

## Como funciona

```text
 portal da Prefeitura ---> tools/scrape.py ---> schedules.json neste repositório
                                                        |
                                                        v
                                      o aplicativo baixa na próxima abertura
                                                        |
                                                        v
                                   tabela do dia certo e próxima saída da linha
```

## Histórico

| Versão | Data | Mudança |
| :-- | :-- | :-- |
| 2.0.0 | 26/12/2026 | Visual novo e horários de São Carlos |

## Apoie

Se ajudou, um Pix é bem-vindo: `f74458dc-2a36-49bd-9250-1cef4365ebb8`

Feito por [Carlos Eduardo](https://github.com/caducosilva), sob licença [MIT](LICENSE).
