package main

import "base:runtime"
import sdl_shadercross "bindings:sdl_shadercross"
import "core:fmt"
import "core:math/linalg"
import "core:log"
import "core:os"
import os2 "core:os/os2"
import "core:path/filepath"
import "core:strings"
import "core:time"
import sdl "vendor:sdl3"

default_context: runtime.Context

GameState :: struct {
	gpu:           ^sdl.GPUDevice,
	window:        ^sdl.Window,
	fill_pipeline: ^sdl.GPUGraphicsPipeline,
	src_path:      string,
	shaders:       Shaders,
}

Shaders :: struct {
	last_write_time:          i64,
	dir:                      string,
	frames_since_last_reload: i8,
}

init_shaders :: proc(game_state: ^GameState) {
	tmp_vert_shader: ^sdl.GPUShader
	tmp_frag_shader: ^sdl.GPUShader

	// TODO: dynamic shader loading
	VERT_SHADER_FILENAME :: "shader.vert.hlsl"
	FRAG_SHADER_FILENAME :: "shader.frag.hlsl"

	when ODIN_DEBUG {
		tmp_vert_shader = compile_shader(game_state, VERT_SHADER_FILENAME)
		if tmp_vert_shader == nil {
			log.errorf("Failed to compile shader: [%s]", VERT_SHADER_FILENAME)
			return
		}

		tmp_frag_shader = compile_shader(game_state, FRAG_SHADER_FILENAME)
		if tmp_frag_shader == nil {
			log.errorf("Failed to compile shader: [%s]", FRAG_SHADER_FILENAME)
			return
		}
	} else {
		panic("release shader loading not implemented yet")
	}

	pipeline_create_info := sdl.GPUGraphicsPipelineCreateInfo {
		vertex_shader = tmp_vert_shader,
		fragment_shader = tmp_frag_shader,
		primitive_type = .TRIANGLELIST,
		target_info = {
			num_color_targets = 1,
			color_target_descriptions = &sdl.GPUColorTargetDescription {
				format = sdl.GetGPUSwapchainTextureFormat(game_state.gpu, game_state.window),
			},
		},
	}

	pipeline_create_info.rasterizer_state.fill_mode = .FILL
	tmp_fill_pipeline := sdl.CreateGPUGraphicsPipeline(game_state.gpu, pipeline_create_info)
	if tmp_fill_pipeline == nil {
		log.errorf("Failed to create GPU graphics pipeline: [%v]", sdl.GetError())
		return
	}

	game_state.fill_pipeline = tmp_fill_pipeline

	sdl.ReleaseGPUShader(game_state.gpu, tmp_vert_shader)
	sdl.ReleaseGPUShader(game_state.gpu, tmp_frag_shader)
}

compile_shader :: proc(state: ^GameState, filename: string) -> ^sdl.GPUShader {
	stage: sdl_shadercross.ShaderStage

	if strings.contains(filename, ".vert") {
		stage = .VERTEX
	} else if strings.contains(filename, ".frag") {
		stage = .FRAGMENT
	} else {
		log.errorf("Invalid shader stage: [%s]", stage)
		return nil
	}

	shader_formats := sdl.GetGPUShaderFormats(state.gpu)
	full_path := filepath.join([]string{state.shaders.dir, filename})

	shader_bytes, _ := os.read_entire_file_or_err(full_path)
	defer delete(shader_bytes)
	shader_source, _ := strings.clone_to_cstring(string(shader_bytes))
	defer delete(shader_source)

	info := sdl_shadercross.HLSL_Info {
		source       = shader_source,
		entrypoint   = "main",
		shader_stage = stage,
	}

    bytecode_size: uint
    spirv := sdl_shadercross.CompileSPIRVFromHLSL(&info, &bytecode_size)
    if spirv == nil {
        log.errorf("Failed to compile to SPIRV from HLSL: [%v]", sdl.GetError())
        return nil
    }
    defer sdl.free(spirv)

    spirv_info := sdl_shadercross.SPIRV_Info {
        bytecode      = cast([^]u8) spirv,
        bytecode_size = bytecode_size,
        entrypoint    = info.entrypoint,
        shader_stage  = info.shader_stage,
    }

    metadata := sdl_shadercross.ReflectGraphicsSPIRV(cast([^]u8) spirv, bytecode_size, info.props)
    if metadata == nil {
        log.errorf("Failed to reflect_graphics_spirv from spirv bytecode: [%v]", sdl.GetError())
        return nil
    }
    
    shader := sdl_shadercross.CompileGraphicsShaderFromSPIRV(state.gpu, &spirv_info, &metadata.resource_info, spirv_info.props)
    if shader == nil {
        log.errorf("Failed to compile graphics shader from HLSL [%s]: [%v]", filename, sdl.GetError())
        return nil
    }

	return shader
}

have_shaders_changed :: proc(shaders: ^Shaders) -> (changed: bool, err: os2.Error) {
	fi := os2.read_all_directory_by_path(shaders.dir, context.temp_allocator) or_return
	latest: i64 = 0
	for f in fi {
		if f.modification_time._nsec > shaders.last_write_time {
			latest = f.modification_time._nsec
		}
	}

	if latest > shaders.last_write_time {
		shaders.last_write_time = latest
		return true, nil
	}
	return false, nil
}

reload_pipeline_if_needed :: proc(game_state: ^GameState) {
	if game_state.shaders.frames_since_last_reload < 30 {
		game_state.shaders.frames_since_last_reload += 1
		return
	}

	game_state.shaders.frames_since_last_reload = 0
	if changed, err := have_shaders_changed(&game_state.shaders); err != nil {
		log.errorf("have shaders changed: {}", err)
		return
	} else if !changed {
		return
	}

	log.info("Shader file change detected, reloading pipeline...")
	init_shaders(game_state)
	log.info("Shader reloading done!")
}

UBO :: struct {
    mvp: matrix[4,4]f32
}
    
main :: proc() {
	game_state := GameState {
		src_path = #directory,
	}

	context.logger = log.create_console_logger()
	default_context = context

	sdl.SetLogPriorities(.VERBOSE)
	sdl.SetLogOutputFunction(
		proc "c" (
			userdata: rawptr,
			category: sdl.LogCategory,
			priority: sdl.LogPriority,
			message: cstring,
		) {
			context = default_context
			#partial switch priority {
			    case .CRITICAL:
				log.fatalf("SDL {}: {}", category, message)
			    case .ERROR:
				log.errorf("SDL {}: {}", category, message)
			    case .DEBUG:
				log.debugf("SDL {}: {}", category, message)
			    case .WARN:
				log.warnf("SDL {}: {}", category, message)
			    case:
				log.infof("SDL {} [{}]: {}", category, priority, message)
			}
		},
		nil,
	)

	ok := sdl.Init({.VIDEO});
	assert(ok)

	game_state.window = sdl.CreateWindow(
		"Hello SDL3",
		1280,
		720,
		{.RESIZABLE, .HIGH_PIXEL_DENSITY},
	);
	assert(game_state.window != nil)

    when ODIN_OS == .Windows {
	    game_state.gpu = sdl.CreateGPUDevice({.DXIL}, true, nil)
    } else when ODIN_OS == .Darwin {
	    game_state.gpu = sdl.CreateGPUDevice({.MSL}, true, nil)
    }
	assert(game_state.gpu != nil)

	ok = sdl.ClaimWindowForGPUDevice(game_state.gpu, game_state.window); assert(ok)

	game_state.shaders = Shaders {
		last_write_time          = 0,
		dir                      = filepath.join([]string{game_state.src_path, "shaders"}),
		frames_since_last_reload = 0,
	}

    // TODO: add exit on failure to compile
	init_shaders(&game_state)

    win_size: [2]i32
    ok = sdl.GetWindowSize(game_state.window, &win_size.x, &win_size.y); assert(ok) 
    aspect := f32(win_size.x) / f32(win_size.y)
    log.debugf("aspect: %f", aspect)

    proj_mat := linalg.matrix4_perspective_f32(linalg.to_radians(f32(70)), aspect, 0.0001, 1000)
    ROTATION_SPEED := linalg.to_radians(f32(90))  // 90 degrees/sec
    rotation : f32 = 0
    prev_tick := sdl.GetTicks()
    
	main_loop: for {
        cur_tick := sdl.GetTicks()
        dt := f32((cur_tick - prev_tick)) / f32(1000)   // % of a second
        prev_tick = cur_tick

		// process events
		ev: sdl.Event
		for sdl.PollEvent(&ev) {
			#partial switch ev.type {
			    case .QUIT:
				break main_loop
			    case .KEY_DOWN:
				if ev.key.scancode == .ESCAPE do break main_loop
				if ev.key.scancode == .Q do break main_loop
			}
		}

		// Check if shaders have changed, if so reload them all
		// NOTE: when we have a lot of them, improve this to only reload the ones that have changed.
		// TODO: Do this every 30 frames or something more reasonable
		reload_pipeline_if_needed(&game_state)

		// update game state

		// render
		// acquire command buffer
		cmd_buf := sdl.AcquireGPUCommandBuffer(game_state.gpu)

		// acquire swapchain texture
		swapchain_tex: ^sdl.GPUTexture
		ok := sdl.WaitAndAcquireGPUSwapchainTexture(cmd_buf, game_state.window, &swapchain_tex, nil, nil);
		assert(ok)

        rotation += ROTATION_SPEED * dt
        model_mat := linalg.matrix4_translate_f32({0, 0, -2}) *  linalg.matrix4_rotate_f32(rotation, {0, 1, 0})
        ubo := UBO {
            mvp = proj_mat * model_mat
        }
        
		if swapchain_tex != nil {
			// begin render pass
			color_target := sdl.GPUColorTargetInfo {
				texture     = swapchain_tex,
				load_op     = .CLEAR,
				clear_color = {0, 0.2, 0.4, 1},
				store_op    = .STORE,
			}
			render_pass := sdl.BeginGPURenderPass(cmd_buf, &color_target, 1, nil)
			sdl.BindGPUGraphicsPipeline(render_pass, game_state.fill_pipeline)
            sdl.PushGPUVertexUniformData(cmd_buf, 0, &ubo, size_of(ubo))
			sdl.DrawGPUPrimitives(render_pass, 3, 1, 0, 0)
			sdl.EndGPURenderPass(render_pass)
		} else {
			log.info("not rendering")
		}

		ok = sdl.SubmitGPUCommandBuffer(cmd_buf);
		assert(ok)
	}
}
