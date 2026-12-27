![Horários de Ônibus](documentacao/imagens/capa.png)

# Horários de Ônibus

Aplicativo Android (Flutter) com os horários de ônibus de **Mogi das Cruzes** e **São Carlos**, em São Paulo.

| Cidade | Fonte | Sem internet |
| :-- |---| :-- |
| Mogi das Cruzes | Portal de mobilidade da Prefeitura, 83 linhas | Sim, os horários ficam no aparelho |
| São Carlos | Portal oficial da concessionária SOU, 40 linhas | Sim, os horários ficam no aparelho |

### [Baixar o aplicativo](https://github.com/caducosilva/horarios-onibus/releases/latest)

<p>
  <img src="documentacao/imagens/tela-1.png" width="250" alt="Linhas de São Carlos">
  <img src="documentacao/imagens/tela-2.png" width="250" alt="Horários da linha">
  <img src="documentacao/imagens/tela-3.png" width="250" alt="Bairros e ruas por onde o ônibus passa">
</p>

## O que o app faz

- Mostra o próximo ônibus de cada linha e quantos minutos faltam.
- Escolhe sozinho a tabela do dia (útil, sábado, domingo ou feriado) e trata a madrugada como parte do dia anterior.
- Guarda as suas linhas no topo com um toque na estrela.
- Mostra os bairros e as ruas por onde passa cada horário e avisa quando o trajeto muda de um horário para outro.
- Busca por número, nome, bairro ou rua.
- Atualiza os horários sozinho a partir deste repositório.

## Instalar

Baixe o APK em [Releases](https://github.com/caducosilva/horarios-onibus/releases/latest). A versão 2.0.0 instala como um aplicativo novo; a 1.x pode ser removida.

## Pastas

| Pasta | Conteúdo |
| :-- |---|
| `app/` | Código do aplicativo |
| `app/assets/schedules.json` | Horários e trajetos das duas cidades |
| `tools/scrape.py` | Coleta as duas cidades e grava o `schedules.json` |
| `tools/sao_carlos.py` | Coleta de São Carlos, usada pelo `scrape.py` |
| `tools/sao_carlos_pontos.json` | Nome dos pontos finais de São Carlos |
| `tools/sao_carlos_bairros.json` | Bairro de cada rua, para não consultar o ViaCEP de novo |

## Atualizar os horários

```bash
python tools/scrape.py            # as duas cidades
python tools/scrape.py mogi       # só Mogi das Cruzes
python tools/scrape.py saocarlos  # só São Carlos
```

Se um dos sites estiver fora do ar, a cidade dele continua com os horários anteriores.

Depois do commit na `main`, os aplicativos instalados recebem os horários novos na próxima abertura.

## De onde vem cada informação

- **Horários e trajetos:** sites oficiais das duas cidades, consultados em 27/12/2026.
- **Bairros de São Carlos:** o nome escrito na própria parada; quando falta, o bairro da rua no [ViaCEP](https://viacep.com.br); quando também falta, o da parada mais próxima, até 400 m. Este último caso é uma aproximação.
- **Mogi das Cruzes:** 9 linhas não têm itinerário publicado pela Prefeitura, e o app não mostra o trajeto delas.

## Como funciona

```text
 sites de Mogi e São Carlos ---> tools/scrape.py ---> schedules.json neste repositório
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
| 2.1.0 | 27/12/2026 | São Carlos com as mesmas telas de Mogi, trajeto por bairro e rua, busca por bairro |
| 2.0.0 | 26/12/2026 | Visual novo e horários de São Carlos |

## Apoie

Se ajudou, um Pix é bem-vindo: `f74458dc-2a36-49bd-9250-1cef4365ebb8`

Feito por [Carlos Eduardo](https://github.com/caducosilva), sob licença [MIT](LICENSE).
