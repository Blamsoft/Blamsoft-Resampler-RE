// Resampler Main
// Copyright 2013 Blamsoft, Inc.
#include <stdlib.h>
#include <math.h>
#include "Jukebox.h"
#include "debug.h"
#include "properties.h"
#include "outputs.h"
#include "dsp.h"

enum tagIndex {
    // custom_properties
    instance,
    downsample_enable,
    downsample_algorithm,
    downsample_env_inv,
    downsample_pitch_inv,
    downsample_env_follow,
    downsample_pitch_follow,
    downsample_rate,
    quantize_enable,
    quantize_algorithm,
    quantize_route,
    quantize_env_inv,
    quantize_pitch_inv,
    quantize_env_follow,
    quantize_pitch_follow,
    quantize_depth,
    upsample_algorithm,
    dry_wet,
    sizeofTags,
};

static void CreateTagTable(int *tags) {
    // Custom Properties
    TJBox_ObjectRef customPropertiesRef = JBox_GetMotherboardObjectRef("/custom_properties");
    // Instance
    TJBox_PropertyRef propertyRef = JBox_MakePropertyRef(customPropertiesRef, "instance");
    TJBox_Tag propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[instance] = (int)propertyTag;
    // Downsampler Enable
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "downsample_enable");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[downsample_enable] = (int)propertyTag;
    // Downsampling Algorithm
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "downsample_algorithm");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[downsample_algorithm] = (int)propertyTag;
    // Downsampler Vol Env Inv
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "downsample_env_inv");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[downsample_env_inv] = (int)propertyTag;
    // Downsampler Pitch Env Inv
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "downsample_pitch_inv");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[downsample_pitch_inv] = (int)propertyTag;
    // Downsampler Vol Env Amount
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "downsample_env_follow");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[downsample_env_follow] = (int)propertyTag;
    // Downsampler Pitch Env Amount
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "downsample_pitch_follow");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[downsample_pitch_follow] = (int)propertyTag;
    // Downsampling Rate
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "downsample_rate");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[downsample_rate] = (int)propertyTag;
    // Quantizer Enable
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "quantize_enable");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[quantize_enable] = (int)propertyTag;
    // Quantization Algorithm
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "quantize_algorithm");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[quantize_algorithm] = (int)propertyTag;
    // Quantization Stage
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "quantize_route");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[quantize_route] = (int)propertyTag;
    // Quantizer Vol Env Inv
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "quantize_env_inv");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[quantize_env_inv] = (int)propertyTag;
    // Quantizer Pitch Env Inv
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "quantize_pitch_inv");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[quantize_pitch_inv] = (int)propertyTag;
    // Quantizer Vol Env Amount
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "quantize_env_follow");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[quantize_env_follow] = (int)propertyTag;
    // Quantizer Pitch Env Amount
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "quantize_pitch_follow");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[quantize_pitch_follow] = (int)propertyTag;
    // Quantization Depth
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "quantize_depth");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[quantize_depth] = (int)propertyTag;
    // Upsampling Algorithm
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "upsample_algorithm");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[upsample_algorithm] = (int)propertyTag;
    // Wet Percentage
    propertyRef = JBox_MakePropertyRef(customPropertiesRef, "dry_wet");
    propertyTag = JBox_GetPropertyTag(propertyRef);
    tags[dry_wet] = (int)propertyTag;
}

typedef struct buffers {
    // buffers
    TJBox_AudioSample *audio_in_left_samples;
    TJBox_AudioSample *audio_in_left_samples_prev;
    TJBox_AudioSample *audio_in_right_samples;
    TJBox_AudioSample *audio_in_right_samples_prev;
    TJBox_AudioSample *audio_out_left_samples;
    TJBox_AudioSample *audio_out_left_samples_prev;
    TJBox_AudioSample *audio_out_right_samples;
    TJBox_AudioSample *audio_out_right_samples_prev;
    TJBox_Value audio_in_left_buffer;
    TJBox_Value audio_in_right_buffer;
    TJBox_Value audio_out_left_buffer;
    TJBox_Value audio_out_right_buffer;
    int audio_in_left_sample_count;
    int audio_in_right_sample_count;
    int audio_out_left_sample_count;
    int audio_out_right_sample_count;
} buffers_t;

typedef struct instance {
    int tags[sizeofTags];
    data_t *data_cur;
    data_t *data_prev;
    outputs_t *outputs_cur;
    outputs_t *outputs_prev;
    buffers_t *buffers;
    dsp_t *dsp_cur;
    dsp_t *dsp_prev;
    bool crossfade;
    double crossfade_counter;
    double crossfade_increment;
} instance_t;

void *JBox_Export_CreateNativeObject(const char iOperation[], const TJBox_Value iParams[], TJBox_UInt32 iParamCount) {
    if (iParams) {} // unused
    SetupDebug();
    WriteDebug("CreateNativeObject: %s\n", iOperation);
    instance_t *myInstance = NULL;
    if (*iOperation == 'I' && iParamCount == 0) {
        // instance
        myInstance = new instance_t;
        CreateTagTable(myInstance->tags);
        myInstance->data_cur = new data_t();
        myInstance->data_prev = new data_t();
        myInstance->outputs_cur = new outputs_t();
        myInstance->outputs_prev = new outputs_t();
        myInstance->buffers = new buffers_t;
        #if BLAM_MALLOC
        int alignment = JBox_GetMemoryAlignment();
        #endif
        myInstance->buffers->audio_in_left_samples = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);
        memset(myInstance->buffers->audio_in_left_samples, 0, BATCH_SIZE);
        myInstance->buffers->audio_in_left_samples_prev = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);
        memset(myInstance->buffers->audio_in_left_samples_prev, 0, BATCH_SIZE);
        myInstance->buffers->audio_in_right_samples = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);
        memset(myInstance->buffers->audio_in_right_samples, 0, BATCH_SIZE);
        myInstance->buffers->audio_in_right_samples_prev = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);
        memset(myInstance->buffers->audio_in_right_samples_prev, 0, BATCH_SIZE);
        myInstance->buffers->audio_out_left_samples = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);
        memset(myInstance->buffers->audio_out_left_samples, 0, BATCH_SIZE);
        myInstance->buffers->audio_out_left_samples_prev = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);
        memset(myInstance->buffers->audio_out_left_samples_prev, 0, BATCH_SIZE);
        myInstance->buffers->audio_out_right_samples = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);
        memset(myInstance->buffers->audio_out_right_samples, 0, BATCH_SIZE);
        myInstance->buffers->audio_out_right_samples_prev = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);
        memset(myInstance->buffers->audio_out_right_samples_prev, 0, BATCH_SIZE);
        myInstance->dsp_cur = new dsp_t(myInstance->data_cur, myInstance->outputs_cur);
        myInstance->dsp_prev = new dsp_t(myInstance->data_prev, myInstance->outputs_prev);
        myInstance->crossfade = false;
        WriteDebug("Created instance! myInstance @ %x\n", myInstance);
    }
    else {
        WriteDebug("CreateNativeObject: iOperation = %s, iParamCount = %d\n", iOperation, iParamCount);
    }
    return myInstance;
}

const char *const bool_names[] = {
    "False",
    "True",
};

const char* const onoffbypass_names[] = {
    "Off",
    "On",
    "Bypass",
};

const char* const downsample_enable_names[] = {
    "Off",
    "On",
};

const char* const downsample_algorithm_names[] = {
    "Classic-1",
    "Classic-2",
    "Classic-3",
    "Classic-4",
    "Classic-5",
    "Classic-6",
    "Modern-1",
    "Modern-2",
    "Modern-3",
    "Modern-4",
    "Modern-5",
    "Modern-6",
};

const char* const quantize_enable_names[] = {
    "Off",
    "On",
};

const char* const quantize_algorithm_names[] = {
    "Scrunch-1",
    "Scrunch-2",
    "Scrunch-3",
    "Scrunch-4",
    "Scrunch-5",
    "Scrunch-6",
    "Scatter-1",
    "Scatter-2",
    "Scatter-3",
    "Scatter-4",
    "Scatter-5",
    "Scatter-6",
};

const char* const quantize_route_names[] = {
    "Pre",
    "Mid",
    "Post",
};

const char* const upsample_algorithm_names[] = {
    "Classic-1",
    "Classic-2",
    "Classic-3",
    "Classic-4",
    "Classic-5",
    "Classic-6",
    "Modern-1",
    "Modern-2",
    "Modern-3",
    "Modern-4",
    "Modern-5",
    "Modern-6",
};

void JBox_Export_RenderRealtime(void *iInstanceData, const TJBox_PropertyDiff iPropertyDiffs[], TJBox_UInt32 iDiffCount) {
    // receive the instance struct
    instance_t *myInstance = (instance_t*)iInstanceData;
    if (!myInstance) {
        WriteDebug("myInstance @ NULL\n");
        return;
    }
    data_t *curData = myInstance->data_cur;
    data_t *prevData = myInstance->data_prev;
    outputs_t *curOutputs = myInstance->outputs_cur;
    outputs_t *prevOutputs = myInstance->outputs_prev;
    buffers_t *myBuffers = myInstance->buffers;
    dsp_t *curDSP = myInstance->dsp_cur;
    dsp_t *prevDSP = myInstance->dsp_prev;
    // process incoming property changes
    if (iDiffCount > 0) {
        for (int i = 0; i < (int)iDiffCount; i++) {
            // update note states
            if (iPropertyDiffs[i].fPropertyRef.fObject == JBox_GetMotherboardObjectRef("/note_states")) {
                continue;
            }
            // update curData
            if (myInstance->tags[instance] == (int)iPropertyDiffs[i].fPropertyTag) {
                WriteDebug("Instance! myInstance @ %x\n", myInstance);
            }
            else if (kJBox_EnvironmentMasterTune == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value master_tune = iPropertyDiffs[i].fCurrentValue;
                curData->master_tune = (int)JBox_GetNumber(master_tune);
                curData->master_tune_value = 440*(double)pow(2, curData->master_tune/1200.0);
                WriteDebug("Master Tune Value: %f\n", curData->master_tune_value);
            }
            else if (kJBox_EnvironmentSystemSampleRate == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value system_sample_rate = iPropertyDiffs[i].fCurrentValue;
                curData->system_sample_rate = (int)JBox_GetNumber(system_sample_rate);
                WriteDebug("System Sample Rate: %d\n", curData->system_sample_rate);
            }
            else if (kJBox_EnvironmentInstanceID == (int)iPropertyDiffs[i].fPropertyTag) {
                WriteDebug("Instance ID!\n");
            }
            else if (kJBox_TransportPlayPos == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value value = iPropertyDiffs[i].fCurrentValue;
                double play_pos = (double)JBox_GetNumber(value);
                curDSP->transport(play_pos);
            }
            else if (kJBox_TransportTempo == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value tempo = iPropertyDiffs[i].fCurrentValue;
                curData->tempo = (double)JBox_GetNumber(tempo);
                WriteDebug("Tempo: %f\n", curData->tempo);
            }
            else if (kJBox_TransportRequestResetAudio == (int)iPropertyDiffs[i].fPropertyTag) {
                curDSP->reset();
            }
            else if (myInstance->tags[downsample_enable] == (int)iPropertyDiffs[i].fPropertyTag) {
                if (!myInstance->crossfade) {
                    // Swap Data
                    data_t *swapData = prevData;
                    prevData = curData;
                    curData = swapData;
                    // Swap DSP
                    dsp_t *swapDSP = prevDSP;
                    prevDSP = curDSP;
                    curDSP = swapDSP;
                    // Initialize
                    curData->copy(prevData);
                    curDSP->init(prevDSP);
                    // Start cross fade
                    myInstance->crossfade = true;
                    myInstance->crossfade_counter = 0.0;
                    myInstance->crossfade_increment = (double)100;
                }
                TJBox_Value downsample_enable = iPropertyDiffs[i].fCurrentValue;
                curData->downsample_enable = JBox_GetBoolean(downsample_enable) != 0;
                WriteDebug("Downsampler Enable: %s\n", bool_names[curData->downsample_enable]);
            }
            else if (myInstance->tags[downsample_algorithm] == (int)iPropertyDiffs[i].fPropertyTag) {
                if (!myInstance->crossfade) {
                    // Swap Data
                    data_t *swapData = prevData;
                    prevData = curData;
                    curData = swapData;
                    // Swap DSP
                    dsp_t *swapDSP = prevDSP;
                    prevDSP = curDSP;
                    curDSP = swapDSP;
                    // Initialize
                    curData->copy(prevData);
                    curDSP->init(prevDSP);
                    // Start cross fade
                    myInstance->crossfade = true;
                    myInstance->crossfade_counter = 0.0;
                    myInstance->crossfade_increment = (double)100;
                }
                TJBox_Value downsample_algorithm = iPropertyDiffs[i].fCurrentValue;
                curData->downsample_algorithm = (int)JBox_GetNumber(downsample_algorithm);
                WriteDebug("Downsampling Algorithm: %s\n", downsample_algorithm_names[curData->downsample_algorithm]);
            }
            else if (myInstance->tags[downsample_env_inv] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value downsample_env_inv = iPropertyDiffs[i].fCurrentValue;
                curData->downsample_env_inv = JBox_GetBoolean(downsample_env_inv) != 0;
                WriteDebug("Downsampler Vol Env Inv: %s\n", bool_names[curData->downsample_env_inv]);
            }
            else if (myInstance->tags[downsample_pitch_inv] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value downsample_pitch_inv = iPropertyDiffs[i].fCurrentValue;
                curData->downsample_pitch_inv = JBox_GetBoolean(downsample_pitch_inv) != 0;
                WriteDebug("Downsampler Pitch Env Inv: %s\n", bool_names[curData->downsample_pitch_inv]);
            }
            else if (myInstance->tags[downsample_env_follow] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value downsample_env_follow = iPropertyDiffs[i].fCurrentValue;
                curData->downsample_env_follow = (int)JBox_GetNumber(downsample_env_follow);
                WriteDebug("Downsampler Vol Env Amount: %d\n", curData->downsample_env_follow);
            }
            else if (myInstance->tags[downsample_pitch_follow] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value downsample_pitch_follow = iPropertyDiffs[i].fCurrentValue;
                curData->downsample_pitch_follow = (int)JBox_GetNumber(downsample_pitch_follow);
                WriteDebug("Downsampler Pitch Env Amount: %d\n", curData->downsample_pitch_follow);
            }
            else if (myInstance->tags[downsample_rate] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value downsample_rate = iPropertyDiffs[i].fCurrentValue;
                curData->downsample_rate = (double)JBox_GetNumber(downsample_rate);
                WriteDebug("Downsampling Rate: %f\n", curData->downsample_rate);
            }
            else if (myInstance->tags[quantize_enable] == (int)iPropertyDiffs[i].fPropertyTag) {
                if (!myInstance->crossfade) {
                    // Swap Data
                    data_t *swapData = prevData;
                    prevData = curData;
                    curData = swapData;
                    // Swap DSP
                    dsp_t *swapDSP = prevDSP;
                    prevDSP = curDSP;
                    curDSP = swapDSP;
                    // Initialize
                    curData->copy(prevData);
                    curDSP->init(prevDSP);
                    // Start cross fade
                    myInstance->crossfade = true;
                    myInstance->crossfade_counter = 0.0;
                    myInstance->crossfade_increment = (double)100;
                }
                TJBox_Value quantize_enable = iPropertyDiffs[i].fCurrentValue;
                curData->quantize_enable = JBox_GetBoolean(quantize_enable) != 0;
                WriteDebug("Quantizer Enable: %s\n", bool_names[curData->quantize_enable]);
            }
            else if (myInstance->tags[quantize_algorithm] == (int)iPropertyDiffs[i].fPropertyTag) {
                if (!myInstance->crossfade) {
                    // Swap Data
                    data_t *swapData = prevData;
                    prevData = curData;
                    curData = swapData;
                    // Swap DSP
                    dsp_t *swapDSP = prevDSP;
                    prevDSP = curDSP;
                    curDSP = swapDSP;
                    // Initialize
                    curData->copy(prevData);
                    curDSP->init(prevDSP);
                    // Start cross fade
                    myInstance->crossfade = true;
                    myInstance->crossfade_counter = 0.0;
                    myInstance->crossfade_increment = (double)100;
                }
                TJBox_Value quantize_algorithm = iPropertyDiffs[i].fCurrentValue;
                curData->quantize_algorithm = (int)JBox_GetNumber(quantize_algorithm);
                WriteDebug("Quantization Algorithm: %s\n", quantize_algorithm_names[curData->quantize_algorithm]);
            }
            else if (myInstance->tags[quantize_route] == (int)iPropertyDiffs[i].fPropertyTag) {
                if (!myInstance->crossfade) {
                    // Swap Data
                    data_t *swapData = prevData;
                    prevData = curData;
                    curData = swapData;
                    // Swap DSP
                    dsp_t *swapDSP = prevDSP;
                    prevDSP = curDSP;
                    curDSP = swapDSP;
                    // Initialize
                    curData->copy(prevData);
                    curDSP->init(prevDSP);
                    // Start cross fade
                    myInstance->crossfade = true;
                    myInstance->crossfade_counter = 0.0;
                    myInstance->crossfade_increment = (double)100;
                }
                TJBox_Value quantize_route = iPropertyDiffs[i].fCurrentValue;
                curData->quantize_route = (int)JBox_GetNumber(quantize_route);
                WriteDebug("Quantization Stage: %s\n", quantize_route_names[curData->quantize_route]);
            }
            else if (myInstance->tags[quantize_env_inv] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value quantize_env_inv = iPropertyDiffs[i].fCurrentValue;
                curData->quantize_env_inv = JBox_GetBoolean(quantize_env_inv) != 0;
                WriteDebug("Quantizer Vol Env Inv: %s\n", bool_names[curData->quantize_env_inv]);
            }
            else if (myInstance->tags[quantize_pitch_inv] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value quantize_pitch_inv = iPropertyDiffs[i].fCurrentValue;
                curData->quantize_pitch_inv = JBox_GetBoolean(quantize_pitch_inv) != 0;
                WriteDebug("Quantizer Pitch Env Inv: %s\n", bool_names[curData->quantize_pitch_inv]);
            }
            else if (myInstance->tags[quantize_env_follow] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value quantize_env_follow = iPropertyDiffs[i].fCurrentValue;
                curData->quantize_env_follow = (int)JBox_GetNumber(quantize_env_follow);
                WriteDebug("Quantizer Vol Env Amount: %d\n", curData->quantize_env_follow);
            }
            else if (myInstance->tags[quantize_pitch_follow] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value quantize_pitch_follow = iPropertyDiffs[i].fCurrentValue;
                curData->quantize_pitch_follow = (int)JBox_GetNumber(quantize_pitch_follow);
                WriteDebug("Quantizer Pitch Env Amount: %d\n", curData->quantize_pitch_follow);
            }
            else if (myInstance->tags[quantize_depth] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value quantize_depth = iPropertyDiffs[i].fCurrentValue;
                curData->quantize_depth = (double)JBox_GetNumber(quantize_depth);
                WriteDebug("Quantization Depth: %f\n", curData->quantize_depth);
            }
            else if (myInstance->tags[upsample_algorithm] == (int)iPropertyDiffs[i].fPropertyTag) {
                if (!myInstance->crossfade) {
                    // Swap Data
                    data_t *swapData = prevData;
                    prevData = curData;
                    curData = swapData;
                    // Swap DSP
                    dsp_t *swapDSP = prevDSP;
                    prevDSP = curDSP;
                    curDSP = swapDSP;
                    // Initialize
                    curData->copy(prevData);
                    curDSP->init(prevDSP);
                    // Start cross fade
                    myInstance->crossfade = true;
                    myInstance->crossfade_counter = 0.0;
                    myInstance->crossfade_increment = (double)100;
                }
                TJBox_Value upsample_algorithm = iPropertyDiffs[i].fCurrentValue;
                curData->upsample_algorithm = (int)JBox_GetNumber(upsample_algorithm);
                WriteDebug("Upsampling Algorithm: %s\n", upsample_algorithm_names[curData->upsample_algorithm]);
            }
            else if (myInstance->tags[dry_wet] == (int)iPropertyDiffs[i].fPropertyTag) {
                TJBox_Value dry_wet = iPropertyDiffs[i].fCurrentValue;
                curData->dry_wet = (double)JBox_GetNumber(dry_wet);
                WriteDebug("Wet Percentage: %f\n", curData->dry_wet);
            }
            else if (kJBox_AudioInputBuffer == iPropertyDiffs[i].fPropertyTag) {
                TJBox_ObjectRef objectRef;
                TJBox_PropertyRef propertyRef;
                objectRef = JBox_GetMotherboardObjectRef("/audio_inputs/audio_in_left");
                propertyRef = JBox_MakePropertyRef(objectRef, "buffer");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value value = JBox_LoadMOMProperty(propertyRef);
                    TJBox_DSPBufferInfo info = JBox_GetDSPBufferInfo(value);
                    WriteDebug("Audio Input Left Buffer! %d samples\n", info.fSampleCount);
                    myBuffers->audio_in_left_buffer = value;
                    myBuffers->audio_in_left_sample_count = (int)info.fSampleCount;
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/audio_inputs/audio_in_right");
                propertyRef = JBox_MakePropertyRef(objectRef, "buffer");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value value = JBox_LoadMOMProperty(propertyRef);
                    TJBox_DSPBufferInfo info = JBox_GetDSPBufferInfo(value);
                    WriteDebug("Audio Input Right Buffer! %d samples\n", info.fSampleCount);
                    myBuffers->audio_in_right_buffer = value;
                    myBuffers->audio_in_right_sample_count = (int)info.fSampleCount;
                    continue;
                }
                WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
            }
            else if (kJBox_AudioInputConnected == iPropertyDiffs[i].fPropertyTag) {
                TJBox_ObjectRef objectRef;
                TJBox_PropertyRef propertyRef;
                objectRef = JBox_GetMotherboardObjectRef("/audio_inputs/audio_in_left");
                propertyRef = JBox_MakePropertyRef(objectRef, "connected");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value audio_in_left_connected = iPropertyDiffs[i].fCurrentValue;
                    curData->audio_in_left_connected = JBox_GetBoolean(audio_in_left_connected) != 0;
                    WriteDebug("Audio Input Left Connected: %s\n", bool_names[curData->audio_in_left_connected]);
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/audio_inputs/audio_in_right");
                propertyRef = JBox_MakePropertyRef(objectRef, "connected");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value audio_in_right_connected = iPropertyDiffs[i].fCurrentValue;
                    curData->audio_in_right_connected = JBox_GetBoolean(audio_in_right_connected) != 0;
                    WriteDebug("Audio Input Right Connected: %s\n", bool_names[curData->audio_in_right_connected]);
                    continue;
                }
                WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
            }
            else if (kJBox_AudioOutputBuffer == iPropertyDiffs[i].fPropertyTag) {
                TJBox_ObjectRef objectRef;
                TJBox_PropertyRef propertyRef;
                objectRef = JBox_GetMotherboardObjectRef("/audio_outputs/audio_out_left");
                propertyRef = JBox_MakePropertyRef(objectRef, "buffer");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value value = JBox_LoadMOMProperty(propertyRef);
                    TJBox_DSPBufferInfo info = JBox_GetDSPBufferInfo(value);
                    WriteDebug("Audio Output Left Buffer! %d samples\n", info.fSampleCount);
                    myBuffers->audio_out_left_buffer = value;
                    myBuffers->audio_out_left_sample_count = (int)info.fSampleCount;
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/audio_outputs/audio_out_right");
                propertyRef = JBox_MakePropertyRef(objectRef, "buffer");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value value = JBox_LoadMOMProperty(propertyRef);
                    TJBox_DSPBufferInfo info = JBox_GetDSPBufferInfo(value);
                    WriteDebug("Audio Output Right Buffer! %d samples\n", info.fSampleCount);
                    myBuffers->audio_out_right_buffer = value;
                    myBuffers->audio_out_right_sample_count = (int)info.fSampleCount;
                    continue;
                }
                WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
            }
            else if (kJBox_AudioOutputConnected == iPropertyDiffs[i].fPropertyTag) {
                TJBox_ObjectRef objectRef;
                TJBox_PropertyRef propertyRef;
                objectRef = JBox_GetMotherboardObjectRef("/audio_outputs/audio_out_left");
                propertyRef = JBox_MakePropertyRef(objectRef, "connected");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value audio_out_left_connected = iPropertyDiffs[i].fCurrentValue;
                    curData->audio_out_left_connected = JBox_GetBoolean(audio_out_left_connected) != 0;
                    WriteDebug("Audio Output Left Connected: %s\n", bool_names[curData->audio_out_left_connected]);
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/audio_outputs/audio_out_right");
                propertyRef = JBox_MakePropertyRef(objectRef, "connected");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value audio_out_right_connected = iPropertyDiffs[i].fCurrentValue;
                    curData->audio_out_right_connected = JBox_GetBoolean(audio_out_right_connected) != 0;
                    WriteDebug("Audio Output Right Connected: %s\n", bool_names[curData->audio_out_right_connected]);
                    continue;
                }
                WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
            }
            else if (kJBox_AudioOutputDSPLatency == iPropertyDiffs[i].fPropertyTag) {
                TJBox_ObjectRef objectRef;
                TJBox_PropertyRef propertyRef;
                objectRef = JBox_GetMotherboardObjectRef("/audio_outputs/audio_out_left");
                propertyRef = JBox_MakePropertyRef(objectRef, "dsp_latency");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    WriteDebug("Audio Output Left DSP Latency!\n");
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/audio_outputs/audio_out_right");
                propertyRef = JBox_MakePropertyRef(objectRef, "dsp_latency");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    WriteDebug("Audio Output Right DSP Latency!\n");
                    continue;
                }
                WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
            }
            else if (kJBox_CVInputValue == iPropertyDiffs[i].fPropertyTag) {
                TJBox_ObjectRef objectRef;
                TJBox_PropertyRef propertyRef;
                objectRef = JBox_GetMotherboardObjectRef("/cv_inputs/dry_wet_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "value");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value dry_wet_cv_value = iPropertyDiffs[i].fCurrentValue;
                    curData->dry_wet_cv_value = (double)JBox_GetNumber(dry_wet_cv_value);
                    if (curData->dry_wet_cv_value > 1.0) curData->dry_wet_cv_value = 1.0;
                    if (curData->dry_wet_cv_value < -1.0) curData->dry_wet_cv_value = -1.0;
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/cv_inputs/depth_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "value");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value depth_cv_value = iPropertyDiffs[i].fCurrentValue;
                    curData->depth_cv_value = (double)JBox_GetNumber(depth_cv_value);
                    if (curData->depth_cv_value > 1.0) curData->depth_cv_value = 1.0;
                    if (curData->depth_cv_value < -1.0) curData->depth_cv_value = -1.0;
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/cv_inputs/rate_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "value");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value rate_cv_value = iPropertyDiffs[i].fCurrentValue;
                    curData->rate_cv_value = (double)JBox_GetNumber(rate_cv_value);
                    if (curData->rate_cv_value > 1.0) curData->rate_cv_value = 1.0;
                    if (curData->rate_cv_value < -1.0) curData->rate_cv_value = -1.0;
                    continue;
                }
                WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
            }
            else if (kJBox_CVInputConnected == iPropertyDiffs[i].fPropertyTag) {
                TJBox_ObjectRef objectRef;
                TJBox_PropertyRef propertyRef;
                objectRef = JBox_GetMotherboardObjectRef("/cv_inputs/dry_wet_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "connected");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value dry_wet_cv_connected = iPropertyDiffs[i].fCurrentValue;
                    curData->dry_wet_cv_connected = JBox_GetBoolean(dry_wet_cv_connected) != 0;
                    WriteDebug("CV Input Dry/Wet Connected: %s\n", bool_names[curData->dry_wet_cv_connected]);
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/cv_inputs/depth_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "connected");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value depth_cv_connected = iPropertyDiffs[i].fCurrentValue;
                    curData->depth_cv_connected = JBox_GetBoolean(depth_cv_connected) != 0;
                    WriteDebug("CV Input Depth Connected: %s\n", bool_names[curData->depth_cv_connected]);
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/cv_inputs/rate_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "connected");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value rate_cv_connected = iPropertyDiffs[i].fCurrentValue;
                    curData->rate_cv_connected = JBox_GetBoolean(rate_cv_connected) != 0;
                    WriteDebug("CV Input Rate Connected: %s\n", bool_names[curData->rate_cv_connected]);
                    continue;
                }
                WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
            }
            else if (kJBox_CVOutputValue == iPropertyDiffs[i].fPropertyTag) {
                TJBox_ObjectRef objectRef;
                TJBox_PropertyRef propertyRef;
                objectRef = JBox_GetMotherboardObjectRef("/cv_outputs/pitch_env_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "value");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    WriteDebug("CV Output Pitch Value!\n");
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/cv_outputs/volume_env_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "value");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    WriteDebug("CV Output Volume Value!\n");
                    continue;
                }
                WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
            }
            else if (kJBox_CVOutputConnected == iPropertyDiffs[i].fPropertyTag) {
                TJBox_ObjectRef objectRef;
                TJBox_PropertyRef propertyRef;
                objectRef = JBox_GetMotherboardObjectRef("/cv_outputs/pitch_env_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "connected");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value pitch_env_cv_connected = iPropertyDiffs[i].fCurrentValue;
                    curData->pitch_env_cv_connected = JBox_GetBoolean(pitch_env_cv_connected) != 0;
                    WriteDebug("CV Output Pitch Connected: %s\n", bool_names[curData->pitch_env_cv_connected]);
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/cv_outputs/volume_env_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "connected");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value volume_env_cv_connected = iPropertyDiffs[i].fCurrentValue;
                    curData->volume_env_cv_connected = JBox_GetBoolean(volume_env_cv_connected) != 0;
                    WriteDebug("CV Output Volume Connected: %s\n", bool_names[curData->volume_env_cv_connected]);
                    continue;
                }
                WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
            }
            else if (kJBox_CVOutputDSPLatency == iPropertyDiffs[i].fPropertyTag) {
                TJBox_ObjectRef objectRef;
                TJBox_PropertyRef propertyRef;
                objectRef = JBox_GetMotherboardObjectRef("/cv_outputs/pitch_env_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "dsp_latency");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    WriteDebug("CV Output Pitch DSP Latency!\n");
                    continue;
                }
                objectRef = JBox_GetMotherboardObjectRef("/cv_outputs/volume_env_cv");
                propertyRef = JBox_MakePropertyRef(objectRef, "dsp_latency");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    WriteDebug("CV Output Volume DSP Latency!\n");
                    continue;
                }
                WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
            }
            else {
                TJBox_ObjectRef customPropertiesRef = JBox_GetMotherboardObjectRef("/custom_properties");
                TJBox_PropertyRef propertyRef = JBox_MakePropertyRef(customPropertiesRef, "builtin_onoffbypass");
                if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {
                    TJBox_Value onoffbypass = iPropertyDiffs[i].fCurrentValue;
                    curData->onoffbypass = (int)JBox_GetNumber(onoffbypass);
                    WriteDebug("onoffbypass: %s\n", onoffbypass_names[curData->onoffbypass]);
                }
                else {
                    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);
                }
            }
        }
    }
    curData->dry_wet_with_cv = curData->dry_wet;
    curData->quantize_depth_with_cv = curData->quantize_depth;
    curData->downsample_rate_with_cv = curData->downsample_rate;
    // Apply CV In
    if (curData->dry_wet_cv_connected) {
        if (curData->dry_wet_cv_value > 0) {
            curData->dry_wet_with_cv += curData->dry_wet_cv_value*(1 - curData->dry_wet_with_cv);
        }
        else {
            curData->dry_wet_with_cv += curData->dry_wet_cv_value*curData->dry_wet_with_cv;
        }
    }
    if (curData->depth_cv_connected) {
        if (curData->depth_cv_value > 0) {
            curData->quantize_depth_with_cv += curData->depth_cv_value*(1 - curData->quantize_depth_with_cv);
        }
        else {
            curData->quantize_depth_with_cv += curData->depth_cv_value*curData->quantize_depth_with_cv;
        }
    }
    if (curData->rate_cv_connected) {
        if (curData->rate_cv_value > 0) {
            curData->downsample_rate_with_cv += curData->rate_cv_value*(1 - curData->downsample_rate_with_cv);
        }
        else {
            curData->downsample_rate_with_cv += curData->rate_cv_value*curData->downsample_rate_with_cv;
        }
    }
    // Unfiltered Values
    curData->downsample_env_follow_value = curData->downsample_env_follow + 0;
    curData->downsample_pitch_follow_value = curData->downsample_pitch_follow + 0;
    curData->quantize_env_follow_value = curData->quantize_env_follow + 0;
    curData->quantize_pitch_follow_value = curData->quantize_pitch_follow + 0;
    // Get Buffer Data
    if (curData->audio_in_left_connected && (curData->onoffbypass != 0 || myInstance->crossfade_counter != curData->system_sample_rate)) {
        JBox_GetDSPBufferData(myBuffers->audio_in_left_buffer, 0, myBuffers->audio_in_left_sample_count, (TJBox_AudioSample *)myBuffers->audio_in_left_samples);
        if (myInstance->crossfade) {
            JBox_GetDSPBufferData(myBuffers->audio_in_left_buffer, 0, myBuffers->audio_in_left_sample_count, (TJBox_AudioSample *)myBuffers->audio_in_left_samples_prev);
        }
    }
    if (curData->audio_in_right_connected && (curData->onoffbypass != 0 || myInstance->crossfade_counter != curData->system_sample_rate)) {
        JBox_GetDSPBufferData(myBuffers->audio_in_right_buffer, 0, myBuffers->audio_in_right_sample_count, (TJBox_AudioSample *)myBuffers->audio_in_right_samples);
        if (myInstance->crossfade) {
            JBox_GetDSPBufferData(myBuffers->audio_in_right_buffer, 0, myBuffers->audio_in_right_sample_count, (TJBox_AudioSample *)myBuffers->audio_in_right_samples_prev);
        }
    }
    // DSP Processing
    TJBox_AudioSample *in_samples[] = {
        myBuffers->audio_in_left_samples,
        myBuffers->audio_in_right_samples,
    };
    TJBox_AudioSample *out_samples[] = {
        myBuffers->audio_out_left_samples,
        myBuffers->audio_out_right_samples,
    };
    curDSP->process(in_samples, out_samples, BATCH_SIZE);
    if (myInstance->crossfade) {
        // cross fade
        TJBox_AudioSample *in_samples_prev[] = {
            myBuffers->audio_in_left_samples_prev,
            myBuffers->audio_in_right_samples_prev,
        };
        TJBox_AudioSample *out_samples_prev[] = {
            myBuffers->audio_out_left_samples_prev,
            myBuffers->audio_out_right_samples_prev,
        };
        prevDSP->process(in_samples_prev, out_samples_prev, BATCH_SIZE);
        for (int i = 0; i < BATCH_SIZE; i++) {
            double cross_fader = (double)myInstance->crossfade_counter/curData->system_sample_rate;
            myBuffers->audio_out_left_samples[i] = (TJBox_AudioSample)(cross_fader*myBuffers->audio_out_left_samples[i] + (1.0-cross_fader)*myBuffers->audio_out_left_samples_prev[i]);
            myBuffers->audio_out_right_samples[i] = (TJBox_AudioSample)(cross_fader*myBuffers->audio_out_right_samples[i] + (1.0-cross_fader)*myBuffers->audio_out_right_samples_prev[i]);
            if (myInstance->crossfade_counter < curData->system_sample_rate) {
                myInstance->crossfade_counter += myInstance->crossfade_increment;
            }
        }
        if (myInstance->crossfade_counter >= curData->system_sample_rate) {
            myInstance->crossfade = false;
        }
    }
    // Silence Detection
    bool audio_out_left_silent = true;
    for (int i = 0; i < myBuffers->audio_out_left_sample_count; i++) {
        if (myBuffers->audio_out_left_samples[i] > kJBox_SilentThreshold || -myBuffers->audio_out_left_samples[i] > kJBox_SilentThreshold) {
            audio_out_left_silent = false;
            break;
        }
    }
    if (!audio_out_left_silent) {
        JBox_SetDSPBufferData(myBuffers->audio_out_left_buffer, 0, myBuffers->audio_out_left_sample_count, (TJBox_AudioSample *)myBuffers->audio_out_left_samples);
    }
    bool audio_out_right_silent = true;
    for (int i = 0; i < myBuffers->audio_out_right_sample_count; i++) {
        if (myBuffers->audio_out_right_samples[i] > kJBox_SilentThreshold || -myBuffers->audio_out_right_samples[i] > kJBox_SilentThreshold) {
            audio_out_right_silent = false;
            break;
        }
    }
    if (!audio_out_right_silent) {
        JBox_SetDSPBufferData(myBuffers->audio_out_right_buffer, 0, myBuffers->audio_out_right_sample_count, (TJBox_AudioSample *)myBuffers->audio_out_right_samples);
    }
    bool outDiff = false;
    // Write RT Owner
    // Write CV Output
    if (curData->pitch_env_cv_connected) {
        if (curOutputs->pitch_env_cv != prevOutputs->pitch_env_cv) {
            TJBox_ObjectRef objectRef = JBox_GetMotherboardObjectRef("/cv_outputs/pitch_env_cv");
            JBox_StoreMOMPropertyAsNumber(objectRef, kJBox_CVOutputValue, curOutputs->pitch_env_cv);
            outDiff = true;
        }
    }
    if (curData->volume_env_cv_connected) {
        if (curOutputs->volume_env_cv != prevOutputs->volume_env_cv) {
            TJBox_ObjectRef objectRef = JBox_GetMotherboardObjectRef("/cv_outputs/volume_env_cv");
            JBox_StoreMOMPropertyAsNumber(objectRef, kJBox_CVOutputValue, curOutputs->volume_env_cv);
            outDiff = true;
        }
    }
    if (outDiff) {
        // Swap Outputs
        outputs_t *swapOutputs = prevOutputs;
        prevOutputs = curOutputs;
        curOutputs = swapOutputs;
        // Initialize
        curOutputs->copy(prevOutputs);
    }
    // Store Data pointers
    myInstance->data_cur = curData;
    myInstance->data_prev = prevData;
    myInstance->outputs_cur = curOutputs;
    myInstance->outputs_prev = prevOutputs;
    // Store DSP pointers
    myInstance->dsp_cur = curDSP;
    myInstance->dsp_prev = prevDSP;
}


