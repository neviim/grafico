const std = @import("std");
const rl = @cImport({
    @cInclude("raylib.h");
    @cInclude("raymath.h");
});

// --- Constantes da simulacao ---
const VELOCIDADE: f32 = 5.0;
const VELOCIDADE_ROT: f32 = 3.0;
const GRAVIDADE: f32 = -20.0;
const FORCA_PULO: f32 = 9.0;
const TAMANHO_GRID: c_int = 40;

// --- Estado do personagem ---
const Personagem = struct {
    pos_x: f32,
    pos_y: f32,
    pos_z: f32,
    velocidade_y: f32,
    no_chao: bool,
    angulo: f32,
};

fn novoPersonagem() Personagem {
    return .{
        .pos_x = 0,
        .pos_y = 0,
        .pos_z = 0,
        .velocidade_y = 0,
        .no_chao = true,
        .angulo = 0,
    };
}

fn vec3(x: f32, y: f32, z: f32) rl.Vector3 {
    return .{ .x = x, .y = y, .z = z };
}

fn cor(r: u8, g: u8, b: u8, a: u8) rl.Color {
    return .{ .r = r, .g = g, .b = b, .a = a };
}

// Cores
const AZUL = rl.Color{ .r = 0, .g = 82, .b = 172, .a = 255 };
const AZUL_ESCURO = rl.Color{ .r = 0, .g = 40, .b = 100, .a = 255 };
const BEGE = rl.Color{ .r = 211, .g = 176, .b = 131, .a = 255 };
const MARROM = rl.Color{ .r = 76, .g = 63, .b = 47, .a = 255 };
const LARANJA = rl.Color{ .r = 255, .g = 161, .b = 0, .a = 255 };
const CINZA = rl.Color{ .r = 130, .g = 130, .b = 130, .a = 255 };
const CINZA_ESCURO = rl.Color{ .r = 80, .g = 80, .b = 80, .a = 255 };
const CEU = rl.Color{ .r = 102, .g = 191, .b = 255, .a = 255 };
const BRANCO = rl.Color{ .r = 255, .g = 255, .b = 255, .a = 255 };

// --- Atualizar input e fisica ---
fn atualizarPersonagem(p: *Personagem, dt: f32) void {
    // Rotacao
    if (rl.IsKeyDown(rl.KEY_LEFT)) p.angulo -= VELOCIDADE_ROT * dt;
    if (rl.IsKeyDown(rl.KEY_RIGHT)) p.angulo += VELOCIDADE_ROT * dt;

    // Direcao de frente
    const dx = @sin(p.angulo);
    const dz = @cos(p.angulo);

    // Movimento frente/tras
    if (rl.IsKeyDown(rl.KEY_UP)) {
        p.pos_x += dx * VELOCIDADE * dt;
        p.pos_z += dz * VELOCIDADE * dt;
    }
    if (rl.IsKeyDown(rl.KEY_DOWN)) {
        p.pos_x -= dx * VELOCIDADE * dt;
        p.pos_z -= dz * VELOCIDADE * dt;
    }

    // Pulo
    if (rl.IsKeyPressed(rl.KEY_SPACE) and p.no_chao) {
        p.velocidade_y = FORCA_PULO;
        p.no_chao = false;
    }

    // Gravidade
    p.velocidade_y += GRAVIDADE * dt;
    p.pos_y += p.velocidade_y * dt;

    // Colisao com o chao
    if (p.pos_y <= 0) {
        p.pos_y = 0;
        p.velocidade_y = 0;
        p.no_chao = true;
    }
}

// --- Camera em terceira pessoa ---
fn atualizarCamera(camera: *rl.Camera3D, p: Personagem) void {
    const dist: f32 = 8.0;
    const altura: f32 = 4.5;

    camera.position = vec3(
        p.pos_x - @sin(p.angulo) * dist,
        p.pos_y + altura,
        p.pos_z - @cos(p.angulo) * dist,
    );

    camera.target = vec3(p.pos_x, p.pos_y + 1.2, p.pos_z);
}

// --- Desenhar o personagem com primitivas 3D ---
fn desenharPersonagem(p: Personagem) void {
    const px = p.pos_x;
    const py = p.pos_y;
    const pz = p.pos_z;
    const sin_a = @sin(p.angulo);
    const cos_a = @cos(p.angulo);

    // Vetor "direita" do personagem
    const rx = cos_a;
    const rz = -sin_a;

    // Pernas
    rl.DrawCapsule(
        vec3(px + rx * 0.12, py + 0.5, pz + rz * 0.12),
        vec3(px + rx * 0.12, py, pz + rz * 0.12),
        0.08,
        8,
        4,
        AZUL_ESCURO,
    );
    rl.DrawCapsule(
        vec3(px - rx * 0.12, py + 0.5, pz - rz * 0.12),
        vec3(px - rx * 0.12, py, pz - rz * 0.12),
        0.08,
        8,
        4,
        AZUL_ESCURO,
    );

    // Torso
    rl.DrawCube(vec3(px, py + 0.85, pz), 0.4, 0.7, 0.22, AZUL);

    // Cabeca
    rl.DrawSphere(vec3(px, py + 1.55, pz), 0.22, BEGE);

    // Olhos
    const fx = sin_a * 0.18;
    const fz = cos_a * 0.18;
    rl.DrawCube(
        vec3(px + fx + rx * 0.07, py + 1.58, pz + fz + rz * 0.07),
        0.05,
        0.05,
        0.05,
        MARROM,
    );
    rl.DrawCube(
        vec3(px + fx - rx * 0.07, py + 1.58, pz + fz - rz * 0.07),
        0.05,
        0.05,
        0.05,
        MARROM,
    );

    // Bracos
    rl.DrawCapsule(
        vec3(px + rx * 0.28, py + 1.15, pz + rz * 0.28),
        vec3(px + rx * 0.36, py + 0.60, pz + rz * 0.36),
        0.06,
        8,
        4,
        LARANJA,
    );
    rl.DrawCapsule(
        vec3(px - rx * 0.28, py + 1.15, pz - rz * 0.28),
        vec3(px - rx * 0.36, py + 0.60, pz - rz * 0.36),
        0.06,
        8,
        4,
        LARANJA,
    );
}

// --- Desenhar o chao com padrao xadrez ---
fn desenharChao() void {
    const metade: i32 = @divTrunc(TAMANHO_GRID, 2);
    var iz: i32 = -metade;
    while (iz < metade) : (iz += 1) {
        var ix: i32 = -metade;
        while (ix < metade) : (ix += 1) {
            const c = if (@mod(ix + iz, 2) == 0) CINZA_ESCURO else CINZA;
            rl.DrawCube(
                vec3(@as(f32, @floatFromInt(ix)) + 0.5, -0.05, @as(f32, @floatFromInt(iz)) + 0.5),
                1.0,
                0.1,
                1.0,
                c,
            );
        }
    }
}

pub fn main() void {
    rl.InitWindow(1280, 720, "Grafico 3D - Zig + Raylib");
    defer rl.CloseWindow();
    rl.SetTargetFPS(60);

    var personagem = novoPersonagem();

    var camera = rl.Camera3D{
        .position = vec3(0, 5, 8),
        .target = vec3(0, 1, 0),
        .up = vec3(0, 1, 0),
        .fovy = 45,
        .projection = rl.CAMERA_PERSPECTIVE,
    };

    while (!rl.WindowShouldClose()) {
        const dt = rl.GetFrameTime();

        atualizarPersonagem(&personagem, dt);
        atualizarCamera(&camera, personagem);

        rl.BeginDrawing();
        defer rl.EndDrawing();

        rl.ClearBackground(CEU);

        rl.BeginMode3D(camera);

        // Chao xadrez
        desenharChao();

        // Grid wireframe por cima
        rl.DrawGrid(TAMANHO_GRID, 1.0);

        // Personagem
        desenharPersonagem(personagem);

        rl.EndMode3D();

        // HUD
        rl.DrawFPS(10, 10);
        rl.DrawText("Setas: mover | Espaco: pular | ESC: sair", 10, 35, 18, CINZA_ESCURO);
    }
}
