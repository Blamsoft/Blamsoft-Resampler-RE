-- Resampler GUI Script
-- Copyright 2014 Blamsoft, Inc.
format_version = "1.0"

front = jbox.panel{
	graphics= { main_node="/root/Panel" },
	widgets = {
		-- Bypass
		jbox.sequence_fader{
			graphics={
				main_node="/root/Fader_Bypass/Fader_Bypass/Fader_Bypass/Handle",
			},
			value="/custom_properties/builtin_onoffbypass",
			-- ui_selector_text = "Off"
			-- ui_selector_text = "On"
			-- ui_selector_text = "Bypass"
		},
		-- Device Name
		jbox.device_name{
			graphics={
				main_node="/root/Device_Name",
			},
		},
	    -- ui_group = "Downsampler"
		-- Downsample Enable
	    jbox.sequence_fader{
			graphics={
				main_node="/root/Downsampler/Downsample_Enable",
				boundaries={left=-3.5, right=3.5, bottom=-7.2, top=7.2},
			},
			value = "/custom_properties/downsample_enable",
			inset1 = 0.5,
			inset2 = 0.5,
			handle_size_mm = 6.5,
			-- ui_name = "Downsampler Enable"
			-- internal_name = "Downsample Enable"
			-- short_ui_name = "Enable"
			-- shortest_ui_name = "En"
			-- ui_selector_text = "Off"
			-- ui_selector_text = "On"
			-- default = 1
			-- crossfade = 10ms
		},
        -- Downsample Enable Lamp
        jbox.sequence_meter{
			graphics={
				main_node="/root/Downsampler/Downsample_Enable_Lamp"
			},
			value = "/custom_properties/downsample_enable",
         },
		-- Algorithm Display
		jbox.value_display{
			graphics={
				main_node="/root/Downsampler/Downsample_Algorithm_Display"
			},
			value = "/custom_properties/downsample_algorithm",
			text_style = "Bold LCD font",
			text_color = { 60, 60, 0, 255},
			-- ui_name = "Downsampling Algorithm"
			-- internal_name = "Downsample Algorithm"
			-- short_ui_name = "Down Alg"
			-- shortest_ui_name = "Algo"
			-- ui_selector_text = "Classic-1"
			-- ui_selector_text = "Classic-2"
			-- ui_selector_text = "Classic-3"
			-- ui_selector_text = "Classic-4"
			-- ui_selector_text = "Classic-5"
			-- ui_selector_text = "Classic-6"
			-- ui_selector_text = "Modern-1"
			-- ui_selector_text = "Modern-2"
			-- ui_selector_text = "Modern-3"
			-- ui_selector_text = "Modern-4"
			-- ui_selector_text = "Modern-5"
			-- ui_selector_text = "Modern-6"
			-- crossfade = 10ms
		},
		-- Algorithm Up/Down
		jbox.up_down_button{
			graphics={
				main_node="/root/Downsampler/Downsample_Algorithm_Up_Down"
			},
			value = "/custom_properties/downsample_algorithm",
		},
		-- Invert Volume Envelope
		jbox.toggle_button{
			graphics={
				main_node="/root/Downsampler/Downsample_Env_Inv"
			},
			value = "/custom_properties/downsample_env_inv",
			-- ui_name = "Downsampler Vol Env Inv"
			-- internal_name = "Downsample Vol Env Inv"
			-- short_ui_name = "Env Inv"
			-- shortest_ui_name = "Inv"
			-- default = false
		},
		-- Invert Pitch Envelope 
		jbox.toggle_button{
			graphics={
				main_node="/root/Downsampler/Downsample_Pitch_Inv"
			},
			value = "/custom_properties/downsample_pitch_inv",
			-- ui_name = "Downsampler Pitch Env Inv"
			-- internal_name = "Downsample Pitch Env Inv"
			-- short_ui_name = "Env Inv"
			-- shortest_ui_name = "Inv"
			-- default = false
		},
		-- Downsample Volume Envelope Amount Knob
		jbox.analog_knob{
			graphics={
				main_node="/root/Downsampler/Downsample_Env_Follow",
				boundaries={left=-8.7, right=8.7, bottom=-14, top=8.7},
				hit_boundaries={left=-8.7, right=8.7, bottom=-8.7, top=8.7},
			},
			value="/custom_properties/downsample_env_follow",
			-- ui_name = "Downsampler Vol Env Amount"
			-- internal_name = "Downsample Vol Env Amt"
			-- short_ui_name = "Env Amt"
			-- shortest_ui_name = "Env"
			-- min = 0
			-- max = 255
			-- stepped = true
		},
		-- Downsample Pitch Envelope Amount Knob
		jbox.analog_knob{
			graphics={
				main_node="/root/Downsampler/Downsample_Pitch_Follow",
				boundaries={left=-8.7, right=8.7, bottom=-14, top=8.7},
				hit_boundaries={left=-8.7, right=8.7, bottom=-8.7, top=8.7},
			},
			value="/custom_properties/downsample_pitch_follow",
			-- ui_name = "Downsampler Pitch Env Amount"
			-- internal_name = "Downsample Pitch Env Amt"
			-- short_ui_name = "Env Amt"
			-- shortest_ui_name = "Env"
			-- min = 0
			-- max = 255
			-- stepped = true
		},
		-- Downsample Rate Knob
		jbox.analog_knob{
			graphics={
				main_node="/root/Downsampler/Downsample_Rate",
				boundaries={left=-17, right=17, bottom=-22, top=17},
				hit_boundaries={left=-17, right=17, bottom=-17, top=17},
			},
			value="/custom_properties/downsample_rate",
			-- ui_name = "Downsampling Rate"
			-- internal_name = "Downsample Rate"
			-- short_ui_name = "Rate"
			-- shortest_ui_name = "Rate"
			-- default = 0.75
			-- data_to_gui = math.pow(2, data_value*8.7846348455575205777914165223737)*100
			-- gui_to_data = math.log10(gui_value/100)/math.log10(2)/8.7846348455575205777914165223737
			-- units = "Hz"
			-- iir = 0.8
		},
		-- ui_group = "Quantizer"
		-- Quantize Enable
	    jbox.sequence_fader{
			graphics={
				main_node="/root/Quantizer/Quantize_Enable",
				boundaries={left=-3.5, right=3.5, bottom=-7.2, top=7.2},
			},
			value = "/custom_properties/quantize_enable",
			inset1 = 0.5,
			inset2 = 0.5,
			handle_size_mm = 6.5,
			-- ui_name = "Quantizer Enable"
			-- internal_name = "Quantize Enable"
			-- short_ui_name = "Enable"
			-- shortest_ui_name = "En"
			-- ui_selector_text = "Off"
			-- ui_selector_text = "On"
			-- default = 1
			-- crossfade = 10ms
		},
		-- Quantize Enable Lamp
	    jbox.sequence_meter{
			graphics={
				main_node="/root/Quantizer/Quantize_Enable_Lamp"
			},
			value = "/custom_properties/quantize_enable",
		},
		-- Algorithm Display
		jbox.value_display{
			graphics={
				main_node="/root/Quantizer/Quantize_Algorithm_Display"
			},
			value = "/custom_properties/quantize_algorithm",
			text_style = "Bold LCD font",
			text_color = { 60, 60, 0, 255},
			-- ui_name = "Quantization Algorithm"
			-- internal_name = "Quantize Algorithm"
			-- short_ui_name = "Quan Alg"
			-- shortest_ui_name = "Algo"
			-- ui_selector_text = "Scrunch-1"
			-- ui_selector_text = "Scrunch-2"
			-- ui_selector_text = "Scrunch-3"
			-- ui_selector_text = "Scrunch-4"
			-- ui_selector_text = "Scrunch-5"
			-- ui_selector_text = "Scrunch-6"
			-- ui_selector_text = "Scatter-1"
			-- ui_selector_text = "Scatter-2"
			-- ui_selector_text = "Scatter-3"
			-- ui_selector_text = "Scatter-4"
			-- ui_selector_text = "Scatter-5"
			-- ui_selector_text = "Scatter-6"
			-- crossfade = 10ms
		},
		-- Quantize Route
		jbox.sequence_fader{
			graphics={
				main_node="/root/Quantizer/Quantize_Route/Quantize_Route_Fader",
				boundaries={left=-8, right=8, bottom=-5, top=5},
			},
			value = "/custom_properties/quantize_route",
			orientation = "horizontal",
			inset1 = 1,
			inset2 = 1,
			handle_size_mm = 3.5,
			-- ui_name = "Quantization Stage"
			-- internal_name = "Quantize Route"
			-- short_ui_name = "Order"
			-- shortest_ui_name = "Ord"
			-- ui_selector_text = "Pre"
			-- ui_selector_text = "Mid"
			-- ui_selector_text = "Post"
			-- crossfade = 10ms
			-- default = 1
		},
		-- Algorithm Up/Down
		jbox.up_down_button{
			graphics={
				main_node="/root/Quantizer/Quantize_Algorithm_Up_Down"
			},
			value = "/custom_properties/quantize_algorithm",
		},
		-- Invert Volume Envelope
		jbox.toggle_button{
			graphics={
				main_node="/root/Quantizer/Quantize_Env_Inv"
			},
			value = "/custom_properties/quantize_env_inv",
			-- ui_name = "Quantizer Vol Env Inv"
			-- internal_name = "Quantize Vol Env Inv"
			-- short_ui_name = "Env Inv"
			-- shortest_ui_name = "Inv"
			-- default = false
		},
		-- Invert Pitch Envelope 
		jbox.toggle_button{
			graphics={
				main_node="/root/Quantizer/Quantize_Pitch_Inv"
			},
			value = "/custom_properties/quantize_pitch_inv",
			-- ui_name = "Quantizer Pitch Env Inv"
			-- internal_name = "Quantize Pitch Env Inv"
			-- short_ui_name = "Env Inv"
			-- shortest_ui_name = "Inv"
			-- default = false
		},
		-- Quantize Volume Envelope Amount Knob
		jbox.analog_knob{
			graphics={
				main_node="/root/Quantizer/Quantize_Env_Follow",
				boundaries={left=-8.7, right=8.7, bottom=-14, top=8.7},
				hit_boundaries={left=-8.7, right=8.7, bottom=-8.7, top=8.7},
			},
			value="/custom_properties/quantize_env_follow",
			-- ui_name = "Quantizer Vol Env Amount"
			-- internal_name = "Quantize Vol Env Amt"
			-- short_ui_name = "Env Amt"
			-- shortest_ui_name = "Env"
			-- min = 0
			-- max = 255
			-- stepped = true
		},
		-- Quantize Pitch Envelope Amount Knob
		jbox.analog_knob{
			graphics={
				main_node="/root/Quantizer/Quantize_Pitch_Follow",
				boundaries={left=-8.7, right=8.7, bottom=-14, top=8.7},
				hit_boundaries={left=-8.7, right=8.7, bottom=-8.7, top=8.7},
			},
			value="/custom_properties/quantize_pitch_follow",
			-- ui_name = "Quantizer Pitch Env Amount"
			-- internal_name = "Quantize Pitch Env Amt"
			-- short_ui_name = "Env Amt"
			-- shortest_ui_name = "Env"
			-- min = 0
			-- max = 255
			-- stepped = true
		},
		-- Quantize Depth Knob
		jbox.analog_knob{
			graphics={
				main_node="/root/Quantizer/Quantize_Depth",
				boundaries={left=-17, right=17, bottom=-22, top=17},
				hit_boundaries={left=-17, right=17, bottom=-17, top=17},
			},
			value="/custom_properties/quantize_depth",
			-- ui_name = "Quantization Depth"
			-- internal_name = "Quantize Depth"
			-- short_ui_name = "Depth"
			-- shortest_ui_name = "Bits"
			-- default = 0.75
			-- data_to_gui = math.pow(2, data_value*2.6780719051126376521296805705106)*2.5
			-- gui_to_data = math.log10(gui_value/2.5)/math.log10(2)/2.6780719051126376521296805705106
			-- units = "Bits"
			-- decimals = 1
			-- iir = 0.8
		},
		-- ui_group = "Upsampler"
		-- Upsample Enable Lamp
	    jbox.sequence_meter{
			graphics={
				main_node="/root/Upsampler/Upsample_Enable_Lamp"
			},
			value = "/custom_properties/downsample_enable",
		},
		-- Algorithm Display
		jbox.value_display{
			graphics={
				main_node="/root/Upsampler/Upsample_Algorithm_Display"
			},
			value = "/custom_properties/upsample_algorithm",
			text_style = "Bold LCD font",
			text_color = { 60, 60, 0, 255},
			-- ui_name = "Upsampling Algorithm"
			-- internal_name = "Upsample Algorithm"
			-- short_ui_name = "Up Alg"
			-- shortest_ui_name = "Algo"
			-- ui_selector_text = "Classic-1"
			-- ui_selector_text = "Classic-2"
			-- ui_selector_text = "Classic-3"
			-- ui_selector_text = "Classic-4"
			-- ui_selector_text = "Classic-5"
			-- ui_selector_text = "Classic-6"
			-- ui_selector_text = "Modern-1"
			-- ui_selector_text = "Modern-2"
			-- ui_selector_text = "Modern-3"
			-- ui_selector_text = "Modern-4"
			-- ui_selector_text = "Modern-5"
			-- ui_selector_text = "Modern-6"
			-- crossfade = 10ms
		},
		-- Algorithm Up/Down
		jbox.up_down_button{
			graphics={
				main_node="/root/Upsampler/Upsample_Algorithm_Up_Down"
			},
			value = "/custom_properties/upsample_algorithm",
		},
		-- ui_group = "none"
		-- Dry/Wet Knob
		jbox.analog_knob{
			graphics={
				main_node="/root/Upsampler/Dry_Wet",
				boundaries={left=-17, right=17, bottom=-22, top=17}
			},
			value="/custom_properties/dry_wet",
			-- ui_name = "Wet Percentage"
			-- short_ui_name = "Dry/Wet"
			-- shortest_ui_name = "Wet"
			-- ui_type = ui_percent
			-- default = 1
			-- iir = 0.8
		},
	},
}

back = jbox.panel{
	graphics={ main_node="/root/Panel" },
	widgets = {
		-- Device Name
		jbox.device_name{
			graphics={
				main_node="/root/Device_Name",
			},
		},
		-- Left Audio In
		jbox.audio_input_socket{
			graphics={
				main_node="/root/Audio_In_Sockets/Audio_In_Socket_Left",
			},
			socket = "/audio_inputs/audio_in_left",
			-- ui_name = "Audio Input Left"
		},
		-- Right Audio In
		jbox.audio_input_socket{
			graphics={
				main_node="/root/Audio_In_Sockets/Audio_In_Socket_Right",
			},
			socket = "/audio_inputs/audio_in_right",
			-- ui_name = "Audio Input Right"
		},
		-- Left Audio Out
		jbox.audio_output_socket{
			graphics={
				main_node="/root/Audio_Out_Sockets/Audio_Out_Socket_Left",
			},
			socket = "/audio_outputs/audio_out_left",
			-- ui_name = "Audio Output Left"
		},
		-- Right Audio Out
		jbox.audio_output_socket{
			graphics={
				main_node="/root/Audio_Out_Sockets/Audio_Out_Socket_Right",
			},
			socket = "/audio_outputs/audio_out_right",
			-- ui_name = "Audio Output Right"
		},
		-- Dry/Wet CV In
		jbox.cv_trim_knob{
			graphics={
				main_node="/root/CV_In_Sockets/Dry_Wet_CV_Trim",
			},
			socket = "/cv_inputs/dry_wet_cv",
		},
		jbox.cv_input_socket{
			graphics={
				main_node="/root/CV_In_Sockets/Dry_Wet_CV_Socket",
			},
			socket = "/cv_inputs/dry_wet_cv",
			-- ui_name = "CV Input Dry/Wet"
			-- value = "/custom_properties/dry_wet"
		},
		-- Depth CV In
		jbox.cv_trim_knob{
			graphics={
				main_node="/root/CV_In_Sockets/Depth_CV_Trim",
			},
			socket = "/cv_inputs/depth_cv",
		},
		jbox.cv_input_socket{
			graphics={
				main_node="/root/CV_In_Sockets/Depth_CV_Socket",
			},
			socket = "/cv_inputs/depth_cv",
			-- ui_name = "CV Input Depth"
			-- value="/custom_properties/quantize_depth"
		},
		-- Rate CV In
		jbox.cv_trim_knob{
			graphics={
				main_node="/root/CV_In_Sockets/Rate_CV_Trim",
			},
			socket = "/cv_inputs/rate_cv",
		},
		jbox.cv_input_socket{
			graphics={
				main_node="/root/CV_In_Sockets/Rate_CV_Socket",
			},
			socket = "/cv_inputs/rate_cv",
			-- ui_name = "CV Input Rate"
			-- value="/custom_properties/downsample_rate"
		},
		-- Pitch Env CV Out
		jbox.cv_output_socket{
			graphics={
				main_node="/root/CV_Out_Sockets/Pitch_Env_CV_Socket",
			},
			socket = "/cv_outputs/pitch_env_cv",
			-- ui_name = "CV Output Pitch"
		},
		-- Volume Env CV Out
		jbox.cv_output_socket{
			graphics={
				main_node="/root/CV_Out_Sockets/Volume_Env_CV_Socket",
			},
			socket = "/cv_outputs/volume_env_cv",
			-- ui_name = "CV Output Volume"
		},
		-- Placeholder
		jbox.placeholder{
			graphics={
				main_node="/root/Placeholder",
			},
		},
	}
}

folded_front = jbox.panel{
	graphics={ main_node="/root/Panel" },
	widgets = {
		-- Bypass
		jbox.sequence_fader{
			graphics={
				main_node="/root/Fader_Bypass/Fader_Bypass/Fader_Bypass/Handle",
			},
			value="/custom_properties/builtin_onoffbypass",
		},
		-- Device Name
		jbox.device_name{
			graphics={
				main_node="/root/Device_Name",
			},
		},
	}
}

folded_back = jbox.panel{
	graphics={ main_node="/root/Panel" },
	widgets = {
		-- Device Name
		jbox.device_name{
			graphics={
				main_node="/root/Device_Name",
			},
		},
	},
	cable_origin = { main_node="/root/Cable_Origin" }
}


