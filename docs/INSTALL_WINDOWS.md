# Instalação no Windows

O projeto não distribui o jogo. Cada usuário precisa fornecer o próprio dump.
O instalador aceita um `.xex` ou uma pasta de dump extraída e copia os arquivos
para uma instalação portátil.

## Instalação

Abra o PowerShell na pasta do projeto e execute:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\installer\Install-Ben10.ps1 -DumpPath 'D:\Dumps\default.xex' -GameDataPath 'D:\Dumps\data'
```

Se o dump já estiver em uma pasta contendo o `.xex`:

```powershell
.\installer\Install-Ben10.ps1 -DumpPath 'D:\Dumps\Ben10'
```

Depois execute `Play-Ben10.cmd` e escolha:

- **ReXGlue Vulkan**: usa o executável Vulkan, quando o payload `bin\vulkan`
  estiver instalado.
- **Glue2GPU D3D12**: usa o executável Windows/D3D12 e o plugin ReGPU, quando o
  payload `bin\d3d12` estiver instalado.

O `.xex` sozinho não contém necessariamente todos os dados do jogo. Se aparecer
um erro de arquivos ausentes, informe também `-GameDataPath` apontando para a
pasta extraída do seu próprio disco/ISO.

## Payloads

Os binários não são gerados pelo instalador. Para uma distribuição, coloque os
artefatos construídos em:

```text
dist/windows/bin/vulkan/ben10_vilgax_attacks.exe
dist/windows/bin/d3d12/ben10_vilgax_attacks.exe
dist/windows/bin/d3d12/librexruntime.dll
dist/windows/bin/d3d12/rexgpu-regpu.dll
```

DLLs de runtime MinGW devem ficar junto do executável D3D12. Nenhum dump ou ISO
deve ser enviado ao GitHub.
