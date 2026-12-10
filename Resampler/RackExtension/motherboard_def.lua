-- Resampler Properties Script
-- Copyright 2013 Blamsoft, Inc.
format_version = "1.0"

custom_properties = jbox.property_set{
    document_owner = {
        properties = {
            downsample_enable = jbox.boolean{
                property_tag = 200,
                default = true,
                ui_name = jbox.ui_text("Downsampler Enable"),
                ui_type = jbox.ui_selector{
                    jbox.ui_text("Off"),
                    jbox.ui_text("On"),
                },
            },
            downsample_algorithm = jbox.number{
                property_tag = 201,
                default = 0,
                steps = 12,
                ui_name = jbox.ui_text("Downsampling Algorithm"),
                ui_type = jbox.ui_selector{
                    jbox.ui_text("Classic-1"),
                    jbox.ui_text("Classic-2"),
                    jbox.ui_text("Classic-3"),
                    jbox.ui_text("Classic-4"),
                    jbox.ui_text("Classic-5"),
                    jbox.ui_text("Classic-6"),
                    jbox.ui_text("Modern-1"),
                    jbox.ui_text("Modern-2"),
                    jbox.ui_text("Modern-3"),
                    jbox.ui_text("Modern-4"),
                    jbox.ui_text("Modern-5"),
                    jbox.ui_text("Modern-6"),
                },
            },
            downsample_env_inv = jbox.boolean{
                property_tag = 202,
                default = false,
                ui_name = jbox.ui_text("Downsampler Vol Env Inv"),
                ui_type = jbox.ui_selector{jbox.ui_text("Off"), jbox.ui_text("On")},
            },
            downsample_pitch_inv = jbox.boolean{
                property_tag = 203,
                default = false,
                ui_name = jbox.ui_text("Downsampler Pitch Env Inv"),
                ui_type = jbox.ui_selector{jbox.ui_text("Off"), jbox.ui_text("On")},
            },
            downsample_env_follow = jbox.number{
                property_tag = 204,
                default = 0,
                ui_name = jbox.ui_text("Downsampler Vol Env Amount"),
                steps = 256,
                ui_type = jbox.ui_linear{
                    min = 0,
                    max = 255,
                    units = {
                        {min_value=0, unit = {template=jbox.ui_text("^0"), base=1, default=true}, decimals=0},
                    },
                },
            },
            downsample_pitch_follow = jbox.number{
                property_tag = 205,
                default = 0,
                ui_name = jbox.ui_text("Downsampler Pitch Env Amount"),
                steps = 256,
                ui_type = jbox.ui_linear{
                    min = 0,
                    max = 255,
                    units = {
                        {min_value=0, unit = {template=jbox.ui_text("^0"), base=1, default=true}, decimals=0},
                    },
                },
            },
            downsample_rate = jbox.number{
                property_tag = 206,
                default = 0.75,
                ui_name = jbox.ui_text("Downsampling Rate"),
                ui_type = jbox.ui_nonlinear({
                    data_to_gui = function(data_value)
                        return math.pow(2, data_value*8.7846348455575205777914165223737)*100;
                    end,
                    gui_to_data = function(gui_value)
                        return math.log10(gui_value/100)/math.log10(2)/8.7846348455575205777914165223737;
                    end,
                    units = {
                        {unit = {template = jbox.ui_text("^0 Hz"), base=1, default=true}, decimals=0}
                    },
                })
            },
            quantize_enable = jbox.boolean{
                property_tag = 207,
                default = true,
                ui_name = jbox.ui_text("Quantizer Enable"),
                ui_type = jbox.ui_selector{
                    jbox.ui_text("Off"),
                    jbox.ui_text("On"),
                },
            },
            quantize_algorithm = jbox.number{
                property_tag = 208,
                default = 0,
                steps = 12,
                ui_name = jbox.ui_text("Quantization Algorithm"),
                ui_type = jbox.ui_selector{
                    jbox.ui_text("Scrunch-1"),
                    jbox.ui_text("Scrunch-2"),
                    jbox.ui_text("Scrunch-3"),
                    jbox.ui_text("Scrunch-4"),
                    jbox.ui_text("Scrunch-5"),
                    jbox.ui_text("Scrunch-6"),
                    jbox.ui_text("Scatter-1"),
                    jbox.ui_text("Scatter-2"),
                    jbox.ui_text("Scatter-3"),
                    jbox.ui_text("Scatter-4"),
                    jbox.ui_text("Scatter-5"),
                    jbox.ui_text("Scatter-6"),
                },
            },
            quantize_route = jbox.number{
                property_tag = 209,
                default = 1,
                steps = 3,
                ui_name = jbox.ui_text("Quantization Stage"),
                ui_type = jbox.ui_selector{
                    jbox.ui_text("Pre"),
                    jbox.ui_text("Mid"),
                    jbox.ui_text("Post"),
                },
            },
            quantize_env_inv = jbox.boolean{
                property_tag = 210,
                default = false,
                ui_name = jbox.ui_text("Quantizer Vol Env Inv"),
                ui_type = jbox.ui_selector{jbox.ui_text("Off"), jbox.ui_text("On")},
            },
            quantize_pitch_inv = jbox.boolean{
                property_tag = 211,
                default = false,
                ui_name = jbox.ui_text("Quantizer Pitch Env Inv"),
                ui_type = jbox.ui_selector{jbox.ui_text("Off"), jbox.ui_text("On")},
            },
            quantize_env_follow = jbox.number{
                property_tag = 212,
                default = 0,
                ui_name = jbox.ui_text("Quantizer Vol Env Amount"),
                steps = 256,
                ui_type = jbox.ui_linear{
                    min = 0,
                    max = 255,
                    units = {
                        {min_value=0, unit = {template=jbox.ui_text("^0"), base=1, default=true}, decimals=0},
                    },
                },
            },
            quantize_pitch_follow = jbox.number{
                property_tag = 213,
                default = 0,
                ui_name = jbox.ui_text("Quantizer Pitch Env Amount"),
                steps = 256,
                ui_type = jbox.ui_linear{
                    min = 0,
                    max = 255,
                    units = {
                        {min_value=0, unit = {template=jbox.ui_text("^0"), base=1, default=true}, decimals=0},
                    },
                },
            },
            quantize_depth = jbox.number{
                property_tag = 214,
                default = 0.75,
                ui_name = jbox.ui_text("Quantization Depth"),
                ui_type = jbox.ui_nonlinear({
                    data_to_gui = function(data_value)
                        return math.pow(2, data_value*2.6780719051126376521296805705106)*2.5;
                    end,
                    gui_to_data = function(gui_value)
                        return math.log10(gui_value/2.5)/math.log10(2)/2.6780719051126376521296805705106;
                    end,
                    units = {
                        {unit = {template = jbox.ui_text("^0 Bits"), base=1, default=true}, decimals=1}
                    },
                })
            },
            upsample_algorithm = jbox.number{
                property_tag = 215,
                default = 0,
                steps = 12,
                ui_name = jbox.ui_text("Upsampling Algorithm"),
                ui_type = jbox.ui_selector{
                    jbox.ui_text("Classic-1"),
                    jbox.ui_text("Classic-2"),
                    jbox.ui_text("Classic-3"),
                    jbox.ui_text("Classic-4"),
                    jbox.ui_text("Classic-5"),
                    jbox.ui_text("Classic-6"),
                    jbox.ui_text("Modern-1"),
                    jbox.ui_text("Modern-2"),
                    jbox.ui_text("Modern-3"),
                    jbox.ui_text("Modern-4"),
                    jbox.ui_text("Modern-5"),
                    jbox.ui_text("Modern-6"),
                },
            },
            dry_wet = jbox.number{
                property_tag = 216,
                default = 1,
                ui_name = jbox.ui_text("Wet Percentage"),
                ui_type = jbox.ui_percent(),
            },
        },
    },
    rtc_owner = {
        properties = {
            instance = jbox.native_object{
                property_tag = 217,
                default = {"Instance", {}}
            },
        }
    },
    rt_owner = {
        properties = {
        }
    }
}

midi_implementation_chart = {
    midi_cc_chart = {
        [12]  = "/custom_properties/downsample_enable",
        [13]  = "/custom_properties/downsample_algorithm",
        [14]  = "/custom_properties/downsample_env_inv",
        [15]  = "/custom_properties/downsample_pitch_inv",
        [16]  = "/custom_properties/downsample_env_follow",
        [17]  = "/custom_properties/downsample_pitch_follow",
        [18]  = "/custom_properties/downsample_rate",
        [19]  = "/custom_properties/quantize_enable",
        [20]  = "/custom_properties/quantize_algorithm",
        [21]  = "/custom_properties/quantize_route",
        [22]  = "/custom_properties/quantize_env_inv",
        [23]  = "/custom_properties/quantize_pitch_inv",
        [24]  = "/custom_properties/quantize_env_follow",
        [25]  = "/custom_properties/quantize_pitch_follow",
        [26]  = "/custom_properties/quantize_depth",
        [27]  = "/custom_properties/upsample_algorithm",
        [28]  = "/custom_properties/dry_wet",
    }
}

remote_implementation_chart = {
    ["/custom_properties/downsample_enable"] = { internal_name = "Downsample Enable", short_ui_name = jbox.ui_text("Enable"), shortest_ui_name = jbox.ui_text("En")},
    ["/custom_properties/downsample_algorithm"] = { internal_name = "Downsample Algorithm", short_ui_name = jbox.ui_text("Down Alg"), shortest_ui_name = jbox.ui_text("Algo")},
    ["/custom_properties/downsample_env_inv"] = { internal_name = "Downsample Vol Env Inv", short_ui_name = jbox.ui_text("Env Inv"), shortest_ui_name = jbox.ui_text("Inv")},
    ["/custom_properties/downsample_pitch_inv"] = { internal_name = "Downsample Pitch Env Inv", short_ui_name = jbox.ui_text("Env Inv"), shortest_ui_name = jbox.ui_text("Inv")},
    ["/custom_properties/downsample_env_follow"] = { internal_name = "Downsample Vol Env Amt", short_ui_name = jbox.ui_text("Env Amt"), shortest_ui_name = jbox.ui_text("Env")},
    ["/custom_properties/downsample_pitch_follow"] = { internal_name = "Downsample Pitch Env Amt", short_ui_name = jbox.ui_text("Env Amt"), shortest_ui_name = jbox.ui_text("Env")},
    ["/custom_properties/downsample_rate"] = { internal_name = "Downsample Rate", short_ui_name = jbox.ui_text("Rate"), shortest_ui_name = jbox.ui_text("Rate")},
    ["/custom_properties/quantize_enable"] = { internal_name = "Quantize Enable", short_ui_name = jbox.ui_text("Enable"), shortest_ui_name = jbox.ui_text("En")},
    ["/custom_properties/quantize_algorithm"] = { internal_name = "Quantize Algorithm", short_ui_name = jbox.ui_text("Quan Alg"), shortest_ui_name = jbox.ui_text("Algo")},
    ["/custom_properties/quantize_route"] = { internal_name = "Quantize Route", short_ui_name = jbox.ui_text("Order"), shortest_ui_name = jbox.ui_text("Ord")},
    ["/custom_properties/quantize_env_inv"] = { internal_name = "Quantize Vol Env Inv", short_ui_name = jbox.ui_text("Env Inv"), shortest_ui_name = jbox.ui_text("Inv")},
    ["/custom_properties/quantize_pitch_inv"] = { internal_name = "Quantize Pitch Env Inv", short_ui_name = jbox.ui_text("Env Inv"), shortest_ui_name = jbox.ui_text("Inv")},
    ["/custom_properties/quantize_env_follow"] = { internal_name = "Quantize Vol Env Amt", short_ui_name = jbox.ui_text("Env Amt"), shortest_ui_name = jbox.ui_text("Env")},
    ["/custom_properties/quantize_pitch_follow"] = { internal_name = "Quantize Pitch Env Amt", short_ui_name = jbox.ui_text("Env Amt"), shortest_ui_name = jbox.ui_text("Env")},
    ["/custom_properties/quantize_depth"] = { internal_name = "Quantize Depth", short_ui_name = jbox.ui_text("Depth"), shortest_ui_name = jbox.ui_text("Bits")},
    ["/custom_properties/upsample_algorithm"] = { internal_name = "Upsample Algorithm", short_ui_name = jbox.ui_text("Up Alg"), shortest_ui_name = jbox.ui_text("Algo")},
    ["/custom_properties/dry_wet"] = { internal_name = "Wet Percentage", short_ui_name = jbox.ui_text("Dry/Wet"), shortest_ui_name = jbox.ui_text("Wet")},
}

ui_groups = {
    {
        ui_name = jbox.ui_text("Downsampler"),
        properties = {
            "/custom_properties/downsample_enable",
            "/custom_properties/downsample_algorithm",
            "/custom_properties/downsample_env_inv",
            "/custom_properties/downsample_pitch_inv",
            "/custom_properties/downsample_env_follow",
            "/custom_properties/downsample_pitch_follow",
            "/custom_properties/downsample_rate",
        }
    },
    {
        ui_name = jbox.ui_text("Quantizer"),
        properties = {
            "/custom_properties/quantize_enable",
            "/custom_properties/quantize_algorithm",
            "/custom_properties/quantize_route",
            "/custom_properties/quantize_env_inv",
            "/custom_properties/quantize_pitch_inv",
            "/custom_properties/quantize_env_follow",
            "/custom_properties/quantize_pitch_follow",
            "/custom_properties/quantize_depth",
        }
    },
    {
        ui_name = jbox.ui_text("Upsampler"),
        properties = {
            "/custom_properties/upsample_algorithm",
        }
    },
}

audio_inputs = {
    audio_in_left = jbox.audio_input{
        ui_name = jbox.ui_text("Audio Input Left")
    },
    audio_in_right = jbox.audio_input{
        ui_name = jbox.ui_text("Audio Input Right")
    },
}

audio_outputs = {
    audio_out_left = jbox.audio_output{
        ui_name = jbox.ui_text("Audio Output Left")
    },
    audio_out_right = jbox.audio_output{
        ui_name = jbox.ui_text("Audio Output Right")
    },
}

cv_inputs = {
    dry_wet_cv = jbox.cv_input{
        ui_name = jbox.ui_text("CV Input Dry/Wet")
    },
    depth_cv = jbox.cv_input{
        ui_name = jbox.ui_text("CV Input Depth")
    },
    rate_cv = jbox.cv_input{
        ui_name = jbox.ui_text("CV Input Rate")
    },
}

cv_outputs = {
    pitch_env_cv = jbox.cv_output{
        ui_name = jbox.ui_text("CV Output Pitch")
    },
    volume_env_cv = jbox.cv_output{
        ui_name = jbox.ui_text("CV Output Volume")
    },
}

jbox.add_stereo_audio_routing_pair{
    left = "/audio_inputs/audio_in_left",
    right = "/audio_inputs/audio_in_right",
}

jbox.add_stereo_audio_routing_pair{
    left = "/audio_outputs/audio_out_left",
    right = "/audio_outputs/audio_out_right",
}

jbox.add_stereo_effect_routing_hint{
    type = "true_stereo",
    left_input = "/audio_inputs/audio_in_left",
    right_input = "/audio_inputs/audio_in_right",
    left_output = "/audio_outputs/audio_out_left",
    right_output = "/audio_outputs/audio_out_right",
}

jbox.add_stereo_audio_routing_target{
    signal_type = "normal",
    left = "/audio_inputs/audio_in_left",
    right = "/audio_inputs/audio_in_right",
    auto_route_enable = true,
}

jbox.add_stereo_audio_routing_target{
    signal_type = "normal",
    left = "/audio_outputs/audio_out_left",
    right = "/audio_outputs/audio_out_right",
    auto_route_enable = true,
}

jbox.set_effect_auto_bypass_routing {
    {"/audio_inputs/audio_in_left", "/audio_outputs/audio_out_left"},
    {"/audio_inputs/audio_in_right", "/audio_outputs/audio_out_right"},
}


