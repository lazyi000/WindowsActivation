# ativação do windows depois de trocar a placa-mãe

Troquei a placa-mãe e o windows voltou pedindo ativação. O botão "troquei o meu hardware" não resolvia nada, porque a licença era OEM e morreu junto com a placa velha. Testei os métodos que aparecem por aí e nenhum funcionou — na maioria das vezes porque o Defender apagava o executável no meio da execução, ou porque a chave genérica não batia com a edição.

O que sobrou disso está aqui: primeiro descobrir em qual dos três casos a máquina caiu, depois ativar de fato.

## os três casos

| chave na BIOS da placa nova | canal antigo | caminho |
|---|---|---|
| existe (`OA3xOriginalProductKey`) | qualquer | reinjetar a chave da placa, ativa na hora |
| vazia | RETAIL | conta microsoft + solução de problemas, ou o script 02 |
| vazia | OEM | a licença morreu com a placa. script 02 |

É essa diferença que decide tudo. Sem ler a BIOS primeiro você fica tentando métodos que não têm como funcionar.

## arquivos

| arquivo | o que faz | mexe no sistema |
|---|---|---|
| `EXECUTAR.bat` | menu, eleva sozinho | não |
| `01-diagnostico.ps1` | lê canal, chave da BIOS, status, rearmes, detecções do Defender | não |
| `02-hwid.ps1` | ativação permanente por ticket digital | sim |
| `03-kms.ps1` | ativação por 180 dias, testa 4 servidores | sim |

## uso

Duplo clique em `EXECUTAR.bat`, aceita o UAC, escolhe `1` e depois `2`.

Por linha de comando, num powershell elevado:

```powershell
.\01-diagnostico.ps1
.\02-hwid.ps1 -Iso D:\      # D: = ISO do windows montada
.\03-kms.ps1                # só se o 02 não fechar
```

O `02` precisa do `gatherosstate.exe`. Ele não vem no windows instalado, sai de dentro da ISO oficial: monta o `.iso` (duplo clique) e roda sem parâmetro, que o script varre os drives sozinho. Se preferir apontar na mão, `-Gs C:\caminho\gatherosstate.exe`.

## lendo a saída do diagnóstico

Três linhas importam.

`chaveBios` — se tiver valor, a placa nova carrega licença própria. Ativa com `slmgr /ipk` e `/ato`, o próprio script imprime os dois comandos prontos.

`descricao` — traz o canal (`RETAIL`, `OEM_SLP`, `OEM:DM`, `VOLUME_KMSCLIENT`). É aqui que você sabe se existe licença transferível ou não.

`status` — `0` é não ativado. É esse número que a marca d'água e o cadeado da personalização leem.

## como funciona

O windows não guarda um "estou ativado" no registro. Ele pergunta ao serviço `sppsvc`, que responde pela classe WMI `SoftwareLicensingProduct`. O campo `LicenseStatus` valendo `1` é o que libera personalização, temas, papel de parede e tira a marca d'água. Não existe interruptor separado para cada coisa — é tudo o mesmo número.

O `02` usa isso a favor: o `gatherosstate.exe` gera um `GenuineTicket.xml` com o hash do hardware atual, o `ClipUp` entrega esse ticket ao `ClipSVC`, e o `/ato` força a ativação. Como o hash é do hardware presente, trocar a placa não atrapalha — é justamente o momento em que o método faz sentido. Depois de ativado, o direito fica gravado no `spp\store` e reinstalar o mesmo windows nessa máquina reativa sozinho.

O `03` é outro modelo: aluga a ativação de um servidor KMS por 180 dias. Instala a GVLK da edição, aponta para o servidor e chama `/ato`. Vale enquanto o servidor existir. Quando vence, roda de novo.

## limites

- **HWID** é permanente e offline, mas exige uma ISO de windows para extrair o `gatherosstate.exe`.
- **KMS** vence em 180 dias e depende de servidor público.
- Nenhum dos dois funciona se o `ClipSVC` estiver quebrado. Nesse caso o `02` imprime os comandos de diagnóstico antes de desistir.
- Nenhum comando local apaga a marca d'água sem virar o `LicenseStatus`. Ela é o windows reportando o estado, não uma camada por cima.

## se o 02 falhar

| sintoma | causa | o que fazer |
|---|---|---|
| `GenuineTicket.xml` não aparece | Defender matou o gerador | conferir `Get-MpThreatDetection`, rodar o gerador na mão |
| ticket existe, status fica 0 | `ClipSVC` travado | `Restart-Service ClipSVC`, ver o log do serviço |
| `/ato` retorna `0xC004F034` | licença não está nesta instalação | `slui 4`, ativação por telefone |

Alternativa ao `02`, quando o problema é ambiente: o pacote [MAS](https://github.com/massgravel/Microsoft-Activation-Scripts) faz o mesmo HWID com as exclusões já prontas.

## requisitos

Windows 10 ou 11, PowerShell 5.1, conta de administrador. Para o `02`, uma ISO oficial do windows (não instala nada, só extrai o `gatherosstate.exe`).

## licença

MIT, 2026. Sem vínculo com a Microsoft.
