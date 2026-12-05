# Glue2GPU + VKD3D-Proton

O caminho Glue2GPU é uma alternativa ao `native_x_renderer` Vulkan atual. Ele
carrega o ReGPU como `rexgpu-regpu.dll`, usando a ABI de plugins do ReXGlue, e
faz a renderização em D3D12. No Linux, o D3D12 é traduzido para Vulkan pelo
VKD3D-Proton dentro do Wine.

## Limites importantes

Glue2GPU/ReGPU é um alvo Windows/clang-cl. O binário Linux não pode carregar
esse plugin, e ativar `BEN10_ENABLE_GLUE2GPU` em uma configuração Linux falha
intencionalmente com uma mensagem clara. O caminho Vulkan existente continua
disponível e não é alterado.

## Preparar fontes

```bash
./scripts/setup_glue2gpu.sh
```

Isso obtém Glue2GPU e a branch `rexglue-driver` do ReGPU em `thirdparty/`.

## Compilar

Compile em um prompt Windows com LLVM/clang-cl, CMake/Ninja, Windows SDK e
`d3dcompiler_47.dll` disponível:

```bash
./scripts/build_glue2gpu_windows.sh
```

O script usa o SDK ReXGlue instalado em `toolchain/ReXGlue/out/install/win-amd64`
e ativa `BEN10_ENABLE_GLUE2GPU=ON`. O CMake estagia `rexgpu-regpu.dll` junto do
executável.

## Testar via Wine

O launcher já baixa/usa VKD3D-Proton e DXVK localmente quando disponíveis. O
DXVK fornece o `dxgi.dll`; o VKD3D-Proton fornece `d3d12.dll`/`d3d12core.dll`.
Para usar versões externas:

```bash
VKD3D_PROTON_DIR=/caminho/para/vkd3d-proton \
  ./scripts/run_game_glue2gpu_wine.sh
```

O launcher usa um prefixo isolado em `out/wine-vkd3d`, força DXGI/D3D12
 nativos, seleciona `--gpu_plugin=regpu` e abre a janela no
monitor 3 (`Northgate`, posição `1920,640`). Para outro prefixo, defina
`WINEPREFIX` explicitamente.

O primeiro boot pode compilar shaders e ficar parado por alguns minutos. Isso é
separado do travamento da tela preta do renderer Vulkan; os logs do Wine e do
ReGPU devem ser analisados antes de comparar desempenho.
