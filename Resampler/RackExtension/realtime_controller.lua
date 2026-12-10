-- Resampler Main
-- Copyright 2013 Blamsoft, Inc.
format_version = "1.0"

rtc_bindings = {
}

global_rtc = {
}

sample_rate_setup = {
	native = {
		22050,
		44100,
		48000,
		88200,
		96000,
		192000
	}
}

rt_input_setup = {
	notify = {
		"/environment/*",
		"/transport/play_pos",
		"/transport/tempo",
		"/transport/request_reset_audio",
		"/custom_properties/*",
        "/audio_inputs/audio_in_left/*",
        "/audio_inputs/audio_in_right/*",
        "/audio_outputs/audio_out_left/*",
        "/audio_outputs/audio_out_right/*",
        "/cv_inputs/dry_wet_cv/*",
        "/cv_inputs/depth_cv/*",
        "/cv_inputs/rate_cv/*",
        "/cv_outputs/pitch_env_cv/*",
        "/cv_outputs/volume_env_cv/*",
	}
}


