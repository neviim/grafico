# Grafico 3D - Zig + Raylib

Demo grafico 3D escrito em **Zig 0.14** com **Raylib 5.5**, demonstrando o poder da
linguagem Zig para aplicacoes graficas em tempo real.

Um personagem humanoide 3D caminha sobre um grid xadrez com camera em terceira pessoa,
fisica de pulo com gravidade e controle por teclado.

## Screenshot

```
  +--------------------------------------------------+
  |  FPS: 60                                         |
  |  Setas: mover | Espaco: pular | ESC: sair        |
  |                                                  |
  |                    O    <- cabeca                 |
  |                   /|\   <- torso + bracos         |
  |                   / \   <- pernas                 |
  |              _____|_____|_____                    |
  |             |     |     |     |                   |
  |             |_____|_____|_____|  <- grid xadrez   |
  |             |     |     |     |                   |
  |             |_____|_____|_____|                   |
  +--------------------------------------------------+
```

## Controles

| Tecla              | Acao                        |
|--------------------|-----------------------------|
| `Seta Esquerda`    | Girar para a esquerda       |
| `Seta Direita`     | Girar para a direita        |
| `Seta Cima`        | Andar para frente           |
| `Seta Baixo`       | Andar para tras             |
| `Barra de Espaco`  | Pular                       |
| `ESC`              | Sair do programa            |

## Pre-requisitos

- **Zig 0.14.0** — [https://ziglang.org/download/](https://ziglang.org/download/)
- **Linux** com servidor X11 e driver OpenGL
- Bibliotecas de desenvolvimento do sistema:

```bash
sudo apt install libgl-dev libx11-dev libxrandr-dev libxinerama-dev libxi-dev libxcursor-dev
```

> **Nota:** Se nao tiver acesso `sudo`, e possivel extrair os headers manualmente
> dos pacotes `.deb` com `apt-get download` + `dpkg-deb -x` e coloca-los em
> `sysinclude/`. O projeto ja inclui os diretorios `sysinclude/` e `syslibs/`
> como alternativa.

## Compilar e executar

```bash
# Compilar
zig build

# Compilar e executar
zig build run

# Build otimizado (release)
zig build -Doptimize=ReleaseFast
```

O executavel sera gerado em `zig-out/bin/grafico`.

## Estrutura do projeto

```
grafico/
├── build.zig          # Script de build — compila raylib C + linka executavel
├── build.zig.zon      # Manifesto do projeto Zig
├── README.md          # Esta documentacao
├── raylib/            # Codigo-fonte C do raylib 5.5
│   ├── raylib.h       #   Header principal da API
│   ├── raymath.h      #   Funcoes matematicas (vetores, matrizes)
│   ├── rcore.c        #   Core: janela, input, timing
│   ├── rshapes.c      #   Desenho de formas 2D/3D
│   ├── rtextures.c    #   Carregamento e manipulacao de texturas
│   ├── rtext.c        #   Renderizacao de texto e fontes
│   ├── rmodels.c      #   Modelos 3D e meshes
│   ├── raudio.c       #   Sistema de audio
│   ├── rglfw.c        #   Integracao GLFW (janela/input nativo)
│   └── external/      #   Dependencias embutidas (GLFW, stb, etc.)
├── sysinclude/        # Headers do sistema (X11, GL) extraidos de .deb
│   ├── GL/
│   ├── KHR/
│   ├── X11/
│   └── xcb/
├── syslibs/           # Symlinks .so para bibliotecas do sistema
└── src/
    └── main.zig       # Codigo principal do demo (240 linhas)
```

## Arquitetura do codigo

### `src/main.zig`

O codigo esta organizado em 5 secoes:

#### 1. Constantes (`VELOCIDADE`, `GRAVIDADE`, `FORCA_PULO`, etc.)

Parametros da simulacao definidos como constantes `comptime`. Altere estes
valores para ajustar a jogabilidade:

```zig
const VELOCIDADE: f32 = 5.0;      // unidades por segundo no plano XZ
const VELOCIDADE_ROT: f32 = 3.0;  // radianos por segundo
const GRAVIDADE: f32 = -20.0;     // aceleracao gravitacional (u/s²)
const FORCA_PULO: f32 = 9.0;      // velocidade Y inicial ao pular
const TAMANHO_GRID: c_int = 40;   // dimensao do grid (40x40 celulas)
```

#### 2. Struct `Personagem`

Estado do personagem com posicao 3D, velocidade vertical, flag de contato
com o chao e angulo de rotacao:

```zig
const Personagem = struct {
    pos_x: f32,          // posicao no eixo X
    pos_y: f32,          // altura (0 = no chao)
    pos_z: f32,          // posicao no eixo Z
    velocidade_y: f32,   // velocidade vertical (positivo = subindo)
    no_chao: bool,       // impede pulo duplo
    angulo: f32,         // direcao visual em radianos
};
```

#### 3. Funcao `atualizarPersonagem`

Processa input do teclado e aplica fisica a cada frame:

- **Rotacao**: `KEY_LEFT` / `KEY_RIGHT` alteram `angulo` continuamente
- **Movimento**: `KEY_UP` / `KEY_DOWN` movem no plano XZ na direcao do angulo
  usando `@sin` / `@cos` multiplicado por `deltaTime`
- **Pulo**: `KEY_SPACE` (edge-triggered via `IsKeyPressed`) aplica impulso
  vertical unico. Flag `no_chao` impede pulo duplo
- **Gravidade**: Aplicada a cada frame. Colisao com `y <= 0` reseta posicao

#### 4. Funcao `desenharPersonagem`

Compoe o personagem 3D a partir de primitivas raylib, todas posicionadas
relativas a base (`pos_x`, `pos_y`, `pos_z`):

| Parte   | Primitiva       | Cor          | Posicao relativa |
|---------|-----------------|--------------|------------------|
| Pernas  | `DrawCapsule`   | Azul escuro  | y: 0.0 a 0.5    |
| Torso   | `DrawCube`      | Azul         | y: 0.85 (centro) |
| Cabeca  | `DrawSphere`    | Bege         | y: 1.55          |
| Olhos   | `DrawCube` x2   | Marrom       | y: 1.58          |
| Bracos  | `DrawCapsule`   | Laranja      | y: 0.60 a 1.15  |

A orientacao das partes segue o `angulo` do personagem atraves de vetores
de direcao calculados com `@sin` / `@cos`:

```
frente  = (sin(angulo), 0, cos(angulo))
direita = (cos(angulo), 0, -sin(angulo))
```

#### 5. Funcao `desenharChao`

Gera um grid xadrez de `40x40` celulas usando `DrawCube` com altura de 0.1
unidades, alternando entre cinza claro e cinza escuro. Um `DrawGrid` wireframe
e sobreposto para dar referencia visual.

### `build.zig`

Compila o raylib 5.5 diretamente a partir do codigo-fonte C com os flags:

- `-DPLATFORM_DESKTOP` + `-DPLATFORM_DESKTOP_GLFW` — backend desktop com GLFW
- `-D_GLFW_X11` — habilita o suporte X11 no GLFW embutido
- `-std=gnu99` — padrao C usado pelo raylib

A API C do raylib e acessada no Zig via `@cImport` / `@cInclude`, sem
necessidade de bindings manuais.

## Fisica simplificada

O sistema de fisica usa integracao de Euler explicita:

```
velocidade_y += GRAVIDADE * dt      // aceleracao
pos_y        += velocidade_y * dt   // deslocamento

se pos_y <= 0:                      // colisao com chao
    pos_y = 0
    velocidade_y = 0
    no_chao = true
```

O pulo atinge altura maxima de aproximadamente **2.0 unidades** com os
parametros padrao (`FORCA_PULO=9.0`, `GRAVIDADE=-20.0`).

## Camera

Camera em terceira pessoa posicionada manualmente (sem uso do mouse):

- **Distancia**: 8 unidades atras do personagem
- **Altura**: 4.5 unidades acima
- **Alvo**: centro do personagem (altura do peito, y + 1.2)
- Segue automaticamente a rotacao do personagem

## Tecnologias

| Componente      | Tecnologia                  |
|-----------------|-----------------------------|
| Linguagem       | Zig 0.14.0                  |
| Graficos        | Raylib 5.5 (OpenGL 3.3)     |
| Janela / Input  | GLFW (embutido no raylib)   |
| Plataforma      | Linux / X11                 |
| Build           | Zig Build System            |

## Licenca

Raylib e distribuido sob licenca zlib/libpng. O codigo do demo e livre para uso.
