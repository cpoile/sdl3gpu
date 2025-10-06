package shadercross

import "core:c"
import SDL "vendor:sdl3"

when ODIN_OS == .Windows {
	@(export) foreign import lib "libs/SDL3_shadercross.lib"
} else {
	@(export) foreign import lib "system:SDL3_shadercross"
}

// when ODIN_OS == .Windows {
// 	foreign import sdl_shadercross {
// 		"libs/windows/SDL3_shadercross.lib",
// 		"libs/windows/spirv-cross-c-shared.lib",
// 	}
// } else when ODIN_OS == .Linux  {
// 	foreign import sdl_shadercross {
// 		"libs/linux/libSDL3_shadercross.so",
// 		"libs/linux/libdxcompiler.so",
// 		"libs/linux/libdxil.so",
// 		"libs/linux/libspirv-cross-c-shared.so",
// 		"libs/linux/libvkd3d-shader.so",
// 		"libs/linux/libvkd3d-utils.so",
// 		"libs/linux/libvkd3d.so",
// 	}
// } else when ODIN_OS == .Darwin {
// 	foreign import sdl_shadercross {
// 		"libs/darwin/libSDL3_shadercross.dylib",
// 		"libs/darwin/libdxcompiler.dylib",
// 		"libs/darwin/libdxil.dylib",
// 		"libs/darwin/libspirv-cross-c-shared.dylib",
// 		"libs/darwin/libvkd3d-shader.dylib",
// 		"libs/darwin/libvkd3d-utils.dylib",
// 		"libs/darwin/libvkd3d.dylib",
// 	}
// } else {
// 	foreign import sdl_shadercross {
// 		"system:libSDL3_shadercross",
// 		"system:libdxcompiler",
// 		"system:libdxil",
// 		"system:libspirv-cross-c-shared",
// 		"system:libvkd3d-shader",
// 		"system:libvkd3d-utils",
// 		"system:libvkd3d",
// 	}
// }

MAJOR_VERSION :: 3
MINOR_VERSION :: 0
MICRO_VERSION :: 0

IOVarType :: enum c.int {
	UNKNOWN = 0,
	INT8    = 1,
	UINT8   = 2,
	INT16   = 3,
	UINT16  = 4,
	INT32   = 5,
	UINT32  = 6,
	INT64   = 7,
	UINT64  = 8,
	FLAT16  = 9,
	FLOAT32 = 10,
	FLOAT64 = 11,
}

ShaderStage :: enum c.int {
	VERTEX   = 0,
	FRAGMENT = 1,
	COMPUTE  = 2,
}

IOVarMetadata :: struct {
	name        : cstring,                   /**< The UTF-8 name of the variable. */
	location    : u32,                       /**< The location of the variable. */
	vector_type : IOVarType,                 /**< The vector type of the variable. */
	vector_size : u32,
}

GraphicsShaderResourceInfo :: struct {
	num_samplers         : u32,              /**< The number of samplers defined in the shader. */
	num_storage_textures : u32,              /**< The number of storage textures defined in the shader. */
	num_storage_buffers  : u32,              /**< The number of storage buffers defined in the shader. */
	num_uniform_buffers  : u32,              /**< The number of uniform buffers defined in the shader. */
}

GraphicsShaderMetadata :: struct {
    resource_info : GraphicsShaderResourceInfo, /**< Sub-struct containing the resource info of the shader. */
	num_inputs    : u32,                           /**< The number of inputs defined in the shader. */
	inputs        : [^]IOVarMetadata,              /**< The inputs defined in the shader. */
	num_outputs   : u32,                           /**< The number of outputs defined in the shader. */
	outputs       : [^]IOVarMetadata,              /**< The outputs defined in the shader. */
}

ComputePipelineMetadata :: struct {
	num_samplers                   : u32,    /**< The number of samplers defined in the shader. */
	num_readonly_storage_textures  : u32,    /**< The number of readonly storage textures defined in the shader. */
	num_readonly_storage_buffers   : u32,    /**< The number of readonly storage buffers defined in the shader. */
	num_readwrite_storage_textures : u32,    /**< The number of read-write storage textures defined in the shader. */
	num_readwrite_storage_buffers  : u32,    /**< The number of read-write storage buffers defined in the shader. */
	num_uniform_buffers            : u32,    /**< The number of uniform buffers defined in the shader. */
	threadcount_x                  : u32,    /**< The number of threads in the X dimension. */
	threadcount_y                  : u32,    /**< The number of threads in the Y dimension. */
	threadcount_z                  : u32,    /**< The number of threads in the Z dimension. */
}

SPIRV_Info :: struct {
	bytecode      : [^]u8,                   /**< The SPIRV bytecode. */
	bytecode_size : uint,                    /**< The length of the SPIRV bytecode. */
	entrypoint    : cstring,                 /**< The entry point function name for the shader in UTF-8. */
	shader_stage  : ShaderStage,             /**< The shader stage to transpile the shader with. */

	props         : SDL.PropertiesID,        /**< A properties ID for extensions. Should be 0 if no extensions are needed. */
}

PROP_SHADER_DEBUG_ENABLE_BOOLEAN         :: "SDL_shadercross.spirv.debug.enable"
PROP_SHADER_DEBUG_NAME_STRING            :: "SDL_shadercross.spirv.debug.name"
PROP_SHADER_CULL_UNUSED_BINDINGS_BOOLEAN :: "SDL_shadercross.spirv.cull_unused_bindings"
PROP_SPIRV_PSSL_COMPATIBILITY_BOOLEAN    :: "SDL_shadercross.spirv.pssl.compatibility"
PROP_SPIRV_MSL_VERSION_STRING            :: "SDL_shadercross.spirv.msl.version"

HLSL_Define :: struct {
	name  : cstring,                         /**< The define name. */
	value : Maybe(string),                   /**< An optional value for the define. Can be NULL. */
}

HLSL_Info :: struct {
	source       : cstring,                  /**< The HLSL source code for the shader. */
	entrypoint   : cstring,                  /**< The entry point function name for the shader in UTF-8. */
	include_dir  : Maybe(cstring),           /**< The include directory for shader code. Optional, can be NULL. */
	defines      : Maybe([^]HLSL_Define),    /**< An array of defines. Optional, can be NULL. If not NULL, must be terminated with a fully NULL define struct. */
	shader_stage : ShaderStage,              /**< The shader stage to compile the shader with. */

	props        : SDL.PropertiesID,         /**< A properties ID for extensions. Should be 0 if no extensions are needed. */
}

@(default_calling_convention="c", link_prefix="SDL_ShaderCross_")
foreign lib {
	Init                                            :: proc() -> bool ---
	Quit                                            :: proc() ---
	GetSPIRVShaderFormats                           :: proc() -> SDL.GPUShaderFormat ---
	TranspileMSLFromSPIRV                           :: proc(info: ^SPIRV_Info) -> rawptr ---
	TranspileHLSLFromSPIRV                          :: proc(info: ^SPIRV_Info) -> rawptr ---
	CompileDXBCFromSPIRV                            :: proc(info: ^SPIRV_Info, size: ^uint) -> rawptr ---
	CompileDXILFromSPIRV                            :: proc(info: ^SPIRV_Info, size: ^uint) -> rawptr ---
	CompileGraphicsShaderFromSPIRV                  :: proc(device: ^SDL.GPUDevice, info: ^SPIRV_Info, resource_info: ^GraphicsShaderResourceInfo, props: SDL.PropertiesID) -> ^SDL.GPUShader ---
	CompileComputePipelineFromSPIRV :: proc(device: ^SDL.GPUDevice, info: ^SPIRV_Info, metadata: ^ComputePipelineMetadata, props: SDL.PropertiesID) -> ^SDL.GPUComputePipeline ---
	ReflectGraphicsSPIRV                            :: proc(bytecode: [^]u8, bytecode_size: uint, props: SDL.PropertiesID) -> ^GraphicsShaderMetadata ---
	ReflectComputeSPIRV                             :: proc(bytecode: [^]u8, bytecode_size: uint, props: SDL.PropertiesID) -> ^ComputePipelineMetadata ---
	GetHLSLShaderFormats                            :: proc() -> SDL.GPUShaderFormat ---
	CompileDXBCFromHLSL                             :: proc(info: ^HLSL_Info, size: ^uint) -> rawptr ---
	CompileDXILFromHLSL                             :: proc(info: ^HLSL_Info, size: ^uint) -> rawptr ---
	CompileSPIRVFromHLSL                            :: proc(info: ^HLSL_Info, size: ^uint) -> rawptr ---
}
