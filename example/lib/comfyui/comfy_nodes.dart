// ComfyUI-style nodes for Stable Diffusion workflows
import 'package:flutter/material.dart';
import 'package:litegraph_dart/litegraph_dart.dart';
import 'comfy_slot_types.dart';

// ============ Loaders ============

/// Checkpoint loader node - loads SD model, CLIP, and VAE
class CheckpointLoaderNode extends LGNode {
  CheckpointLoaderNode()
      : super(id: 0, type: 'loaders/checkpoint', title: 'Load Checkpoint') {
    addOutput('MODEL', ComfySlotType.model.typeName);
    addOutput('CLIP', ComfySlotType.clip.typeName);
    addOutput('VAE', ComfySlotType.vae.typeName);

    addWidget(
      LGWidgetType.combo,
      'ckpt_name',
      'v1-5-pruned.safetensors',
      options: {
        'values': [
          'v1-5-pruned.safetensors',
          'sd_xl_base_1.0.safetensors',
          'sdxl_turbo.safetensors',
        ],
      },
    );

    bgcolor = ComfyCategoryColors.loaders;
    size = const LGSize(width: 200, height: 100);
  }

  @override
  void onExecute() {
    // In a real implementation, this would load the model
    setOutputData(0, {'type': 'MODEL', 'name': properties['ckpt_name']});
    setOutputData(1, {'type': 'CLIP', 'name': properties['ckpt_name']});
    setOutputData(2, {'type': 'VAE', 'name': properties['ckpt_name']});
  }
}

/// VAE loader node
class VAELoaderNode extends LGNode {
  VAELoaderNode() : super(id: 0, type: 'loaders/vae', title: 'Load VAE') {
    addOutput('VAE', ComfySlotType.vae.typeName);

    addWidget(
      LGWidgetType.combo,
      'vae_name',
      'vae-ft-mse-840000',
      options: {
        'values': [
          'vae-ft-mse-840000',
          'sdxl_vae.safetensors',
        ],
      },
    );

    bgcolor = ComfyCategoryColors.loaders;
    size = const LGSize(width: 180, height: 70);
  }

  @override
  void onExecute() {
    setOutputData(0, {'type': 'VAE', 'name': properties['vae_name']});
  }
}

/// LoRA loader node
class LoRALoaderNode extends LGNode {
  LoRALoaderNode() : super(id: 0, type: 'loaders/lora', title: 'Load LoRA') {
    addInput('model', ComfySlotType.model.typeName);
    addInput('clip', ComfySlotType.clip.typeName);
    addOutput('MODEL', ComfySlotType.model.typeName);
    addOutput('CLIP', ComfySlotType.clip.typeName);

    addWidget(LGWidgetType.combo, 'lora_name', 'None', options: {
      'values': ['None', 'add_detail.safetensors', 'epi_noiseoffset2.safetensors'],
    });
    addWidget(LGWidgetType.slider, 'strength_model', 1.0, options: {
      'min': -10.0,
      'max': 10.0,
      'step': 0.01,
    });
    addWidget(LGWidgetType.slider, 'strength_clip', 1.0, options: {
      'min': -10.0,
      'max': 10.0,
      'step': 0.01,
    });

    bgcolor = ComfyCategoryColors.loaders;
    size = const LGSize(width: 200, height: 130);
  }

  @override
  void onExecute() {
    final model = getInputData(0);
    final clip = getInputData(1);
    // Apply LoRA (simulated)
    setOutputData(0, model);
    setOutputData(1, clip);
  }
}

// ============ Conditioning ============

/// CLIP Text Encode node - encodes text prompts
class CLIPTextEncodeNode extends LGNode {
  CLIPTextEncodeNode()
      : super(id: 0, type: 'conditioning/clip_encode', title: 'CLIP Text Encode') {
    addInput('clip', ComfySlotType.clip.typeName);
    addOutput('CONDITIONING', ComfySlotType.conditioning.typeName);

    addWidget(LGWidgetType.text, 'text', 'beautiful landscape', options: {
      'multiline': true,
    });

    bgcolor = ComfyCategoryColors.conditioning;
    size = const LGSize(width: 220, height: 100);
  }

  @override
  void onExecute() {
    final clip = getInputData(0);
    final text = properties['text'] as String? ?? '';
    setOutputData(0, {
      'type': 'CONDITIONING',
      'text': text,
      'clip': clip,
    });
  }
}

/// Conditioning combine node
class ConditioningCombineNode extends LGNode {
  ConditioningCombineNode()
      : super(
            id: 0, type: 'conditioning/combine', title: 'Conditioning Combine') {
    addInput('cond_1', ComfySlotType.conditioning.typeName);
    addInput('cond_2', ComfySlotType.conditioning.typeName);
    addOutput('CONDITIONING', ComfySlotType.conditioning.typeName);

    bgcolor = ComfyCategoryColors.conditioning;
    size = const LGSize(width: 180, height: 80);
  }

  @override
  void onExecute() {
    final cond1 = getInputData(0);
    final cond2 = getInputData(1);
    setOutputData(0, {'type': 'CONDITIONING', 'combined': [cond1, cond2]});
  }
}

// ============ Latent ============

/// Empty latent image node
class EmptyLatentImageNode extends LGNode {
  EmptyLatentImageNode()
      : super(id: 0, type: 'latent/empty', title: 'Empty Latent Image') {
    addOutput('LATENT', ComfySlotType.latent.typeName);

    addWidget(LGWidgetType.number, 'width', 512, options: {
      'min': 64,
      'max': 4096,
      'step': 64,
    });
    addWidget(LGWidgetType.number, 'height', 512, options: {
      'min': 64,
      'max': 4096,
      'step': 64,
    });
    addWidget(LGWidgetType.number, 'batch_size', 1, options: {
      'min': 1,
      'max': 64,
    });

    bgcolor = ComfyCategoryColors.latent;
    size = const LGSize(width: 180, height: 120);
  }

  @override
  void onExecute() {
    setOutputData(0, {
      'type': 'LATENT',
      'width': properties['width'],
      'height': properties['height'],
      'batch': properties['batch_size'],
    });
  }
}

/// VAE decode node - converts latent to image
class VAEDecodeNode extends LGNode {
  VAEDecodeNode() : super(id: 0, type: 'latent/vae_decode', title: 'VAE Decode') {
    addInput('samples', ComfySlotType.latent.typeName);
    addInput('vae', ComfySlotType.vae.typeName);
    addOutput('IMAGE', ComfySlotType.image.typeName);

    bgcolor = ComfyCategoryColors.latent;
    size = const LGSize(width: 160, height: 80);
  }

  @override
  void onExecute() {
    final samples = getInputData(0);
    final vae = getInputData(1);
    setOutputData(0, {
      'type': 'IMAGE',
      'samples': samples,
      'vae': vae,
    });
  }
}

/// VAE encode node - converts image to latent
class VAEEncodeNode extends LGNode {
  VAEEncodeNode() : super(id: 0, type: 'latent/vae_encode', title: 'VAE Encode') {
    addInput('pixels', ComfySlotType.image.typeName);
    addInput('vae', ComfySlotType.vae.typeName);
    addOutput('LATENT', ComfySlotType.latent.typeName);

    bgcolor = ComfyCategoryColors.latent;
    size = const LGSize(width: 160, height: 80);
  }

  @override
  void onExecute() {
    final pixels = getInputData(0);
    final vae = getInputData(1);
    setOutputData(0, {
      'type': 'LATENT',
      'pixels': pixels,
      'vae': vae,
    });
  }
}

// ============ Sampling ============

/// KSampler node - the main sampling node
class KSamplerNode extends LGNode {
  KSamplerNode() : super(id: 0, type: 'sampling/ksampler', title: 'KSampler') {
    addInput('model', ComfySlotType.model.typeName);
    addInput('positive', ComfySlotType.conditioning.typeName);
    addInput('negative', ComfySlotType.conditioning.typeName);
    addInput('latent_image', ComfySlotType.latent.typeName);
    addOutput('LATENT', ComfySlotType.latent.typeName);

    addWidget(LGWidgetType.number, 'seed', 0, options: {
      'min': 0,
      'max': 0xFFFFFFFF,
    });
    addWidget(LGWidgetType.number, 'steps', 20, options: {
      'min': 1,
      'max': 100,
    });
    addWidget(LGWidgetType.slider, 'cfg', 7.0, options: {
      'min': 1.0,
      'max': 30.0,
      'step': 0.5,
    });
    addWidget(LGWidgetType.combo, 'sampler_name', 'euler', options: {
      'values': ['euler', 'euler_ancestral', 'dpmpp_2m', 'dpmpp_sde', 'ddim'],
    });
    addWidget(LGWidgetType.combo, 'scheduler', 'normal', options: {
      'values': ['normal', 'karras', 'exponential', 'sgm_uniform'],
    });
    addWidget(LGWidgetType.slider, 'denoise', 1.0, options: {
      'min': 0.0,
      'max': 1.0,
      'step': 0.01,
    });

    bgcolor = ComfyCategoryColors.sampling;
    size = const LGSize(width: 220, height: 220);
  }

  @override
  void onExecute() {
    final model = getInputData(0);
    final positive = getInputData(1);
    final negative = getInputData(2);
    final latent = getInputData(3);

    setOutputData(0, {
      'type': 'LATENT',
      'model': model,
      'positive': positive,
      'negative': negative,
      'latent': latent,
      'seed': properties['seed'],
      'steps': properties['steps'],
      'cfg': properties['cfg'],
      'sampler': properties['sampler_name'],
      'scheduler': properties['scheduler'],
    });
  }
}

/// KSampler Advanced node
class KSamplerAdvancedNode extends LGNode {
  KSamplerAdvancedNode()
      : super(id: 0, type: 'sampling/ksampler_advanced', title: 'KSampler (Advanced)') {
    addInput('model', ComfySlotType.model.typeName);
    addInput('positive', ComfySlotType.conditioning.typeName);
    addInput('negative', ComfySlotType.conditioning.typeName);
    addInput('latent_image', ComfySlotType.latent.typeName);
    addOutput('LATENT', ComfySlotType.latent.typeName);

    addWidget(LGWidgetType.toggle, 'add_noise', true);
    addWidget(LGWidgetType.number, 'noise_seed', 0);
    addWidget(LGWidgetType.number, 'steps', 20);
    addWidget(LGWidgetType.slider, 'cfg', 8.0, options: {'min': 0.0, 'max': 100.0});
    addWidget(LGWidgetType.combo, 'sampler_name', 'euler', options: {
      'values': ['euler', 'euler_ancestral', 'dpmpp_2m', 'dpmpp_sde'],
    });
    addWidget(LGWidgetType.combo, 'scheduler', 'normal', options: {
      'values': ['normal', 'karras', 'exponential'],
    });
    addWidget(LGWidgetType.number, 'start_at_step', 0);
    addWidget(LGWidgetType.number, 'end_at_step', 10000);
    addWidget(LGWidgetType.toggle, 'return_with_leftover_noise', false);

    bgcolor = ComfyCategoryColors.sampling;
    size = const LGSize(width: 240, height: 280);
  }

  @override
  void onExecute() {
    setOutputData(0, {'type': 'LATENT', 'sampled': true});
  }
}

// ============ Image ============

/// Save image node
class SaveImageNode extends LGNode {
  SaveImageNode() : super(id: 0, type: 'image/save', title: 'Save Image') {
    addInput('images', ComfySlotType.image.typeName);

    addWidget(LGWidgetType.string, 'filename_prefix', 'ComfyUI');

    bgcolor = ComfyCategoryColors.image;
    size = const LGSize(width: 180, height: 70);
  }

  @override
  void onExecute() {
    // In real implementation, would save to disk
    debugPrint('Saving image: ${properties['filename_prefix']}');
  }
}

/// Preview image node
class PreviewImageNode extends LGNode {
  PreviewImageNode() : super(id: 0, type: 'image/preview', title: 'Preview Image') {
    addInput('images', ComfySlotType.image.typeName);

    bgcolor = ComfyCategoryColors.image;
    size = const LGSize(width: 160, height: 60);
  }

  @override
  void onExecute() {
    // Preview would be shown in UI
  }
}

/// Load image node
class LoadImageNode extends LGNode {
  LoadImageNode() : super(id: 0, type: 'image/load', title: 'Load Image') {
    addOutput('IMAGE', ComfySlotType.image.typeName);
    addOutput('MASK', ComfySlotType.mask.typeName);

    addWidget(LGWidgetType.string, 'image', 'example.png');

    bgcolor = ComfyCategoryColors.image;
    size = const LGSize(width: 180, height: 80);
  }

  @override
  void onExecute() {
    setOutputData(0, {'type': 'IMAGE', 'path': properties['image']});
    setOutputData(1, {'type': 'MASK'});
  }
}

// ============ Registration ============

/// Register all ComfyUI nodes
void registerComfyNodes() {
  // Loaders
  litegraph.registerNodeType(
    'loaders/checkpoint',
    () => CheckpointLoaderNode(),
    title: 'Load Checkpoint',
    description: 'Loads a Stable Diffusion checkpoint',
  );
  litegraph.registerNodeType(
    'loaders/vae',
    () => VAELoaderNode(),
    title: 'Load VAE',
    description: 'Loads a VAE model',
  );
  litegraph.registerNodeType(
    'loaders/lora',
    () => LoRALoaderNode(),
    title: 'Load LoRA',
    description: 'Loads and applies a LoRA',
  );

  // Conditioning
  litegraph.registerNodeType(
    'conditioning/clip_encode',
    () => CLIPTextEncodeNode(),
    title: 'CLIP Text Encode',
    description: 'Encodes text using CLIP',
  );
  litegraph.registerNodeType(
    'conditioning/combine',
    () => ConditioningCombineNode(),
    title: 'Conditioning Combine',
    description: 'Combines two conditioning inputs',
  );

  // Latent
  litegraph.registerNodeType(
    'latent/empty',
    () => EmptyLatentImageNode(),
    title: 'Empty Latent Image',
    description: 'Creates an empty latent image',
  );
  litegraph.registerNodeType(
    'latent/vae_decode',
    () => VAEDecodeNode(),
    title: 'VAE Decode',
    description: 'Decodes latent to image',
  );
  litegraph.registerNodeType(
    'latent/vae_encode',
    () => VAEEncodeNode(),
    title: 'VAE Encode',
    description: 'Encodes image to latent',
  );

  // Sampling
  litegraph.registerNodeType(
    'sampling/ksampler',
    () => KSamplerNode(),
    title: 'KSampler',
    description: 'Main sampling node',
  );
  litegraph.registerNodeType(
    'sampling/ksampler_advanced',
    () => KSamplerAdvancedNode(),
    title: 'KSampler (Advanced)',
    description: 'Advanced sampling with more options',
  );

  // Image
  litegraph.registerNodeType(
    'image/save',
    () => SaveImageNode(),
    title: 'Save Image',
    description: 'Saves images to disk',
  );
  litegraph.registerNodeType(
    'image/preview',
    () => PreviewImageNode(),
    title: 'Preview Image',
    description: 'Previews images in UI',
  );
  litegraph.registerNodeType(
    'image/load',
    () => LoadImageNode(),
    title: 'Load Image',
    description: 'Loads an image from disk',
  );
}
