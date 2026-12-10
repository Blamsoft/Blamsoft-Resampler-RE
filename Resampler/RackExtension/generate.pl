# Copyright 2013 Blamsoft, Inc.

# Enhancement: there could be an objectRef table similar to tag table

use strict;
use warnings;
use Cwd;
use constant true => 1;
use constant false => 0;
use constant verbose => 0;

my $info_lua = "./info.lua";
my $hdgui_lua = "./GUI/resources/scripts/hdgui.lua";
my $motherboard_def_lua = "./motherboard_def.lua";
my $texts_lua = "./Resources/English/texts.lua";
my $realtime_controller_lua = "./realtime_controller.lua";
my $display_lua = "./display.lua";
my $main_cpp = "./main.cpp";
my $properties_h = "./properties.h";
my $outputs_h = "./outputs.h";
my $dsp_cpp = "./dsp.cpp"; 
my $dsp_h = "./dsp.h";
my $fp_type = "double";

my $dir = cwd();
$dir =~ /Blamsoft\/(\w*)\/RackExtension/;
my $directory_name = $1;

my $errors = 0;
sub error {
	print "Error: $_[0]";
	$errors++;
}

sub abort_check {
	if ($errors) {
		print "$errors errors found\n";
		exit 1;
	}
}

# Parse info
my @info = ();
my $device_type;
my $project_name;
my $accepts_notes;
unless (-e $info_lua) {
    error("info.lua not found\n");
    exit 1;
}
open (MYFILE, $info_lua);
while (<MYFILE>) {
	chomp;
	push @info, $_;
}
close MYFILE;

foreach my $line (@info) {
	if ($line =~ /long_name\s*=\s*"([-\w\s]+)"/) {
		if (length($1) > 40) {
            error("Long Name $1 is too long\n");
        }
	}
	if ($line =~ /medium_name\s*=\s*"([-\w\s]+)"/) {
		if (length($1) > 20) {
            error("Medium Name $1 is too long\n");
        }
		$project_name = $1;
	}
	if ($line =~ /short_name\s*=\s*"([-\w\s]+)"/) {
		if (length($1) > 10) {
            error("Short Name $1 is too long\n");
        }
	}
	if ($line =~ /device_type\s*=\s*"(\w+)"/) {
		$device_type = $1;
	}
	if ($line =~ /accepts_notes\s*=\s*true/) {
		$accepts_notes = true;
	}
}
unless ($device_type eq "studio_fx" or $device_type eq "creative_fx" or $device_type eq "instrument" or $device_type eq "helper") {
	error("Could not parse device type\n");
}

abort_check();

# Parse hdgui
my @hdgui = ();

open (MYFILE, $hdgui_lua);
while (<MYFILE>) {
	chomp;
	push @hdgui, $_;
}
close MYFILE;

my $scope = 0;

my $cur_type = "";
my $cur_c_type = "";
my $cur_property = "";
my $cur_ui_group = "";
my $cur_audio_input = "";
my $cur_audio_output = "";
my $cur_cv_input = "";
my $cur_cv_output = "";
my $display_function = "";
my @display_properties = ();
my %properties = ();
my %ui_groups = ();
my %audio_inputs = ();
my %audio_outputs = ();
my %cv_inputs = ();
my %cv_outputs = ();
my @property_keys = ();
my @ui_group_keys = ();
my @audio_input_keys = ();
my @audio_output_keys = ();
my @cv_input_keys = ();
my @cv_output_keys = ();
my $lcd = false;
my %specified_ccs = ();

foreach my $line (@hdgui) {
	if ($scope eq 2) {
		if ($line =~ /jbox\.(\w*)/) {
			if ($1 eq "toggle_button") {
				$cur_type = "boolean";
				$cur_c_type = "bool";
			}
			elsif ($1 eq "momentary_button") {
				$cur_type = "boolean";
				$cur_c_type = "bool";
			}
			elsif ($1 eq "value_display") {
				$cur_type = "number";
				$cur_c_type = "$fp_type";
			}
			elsif ($1 eq "popup_button") {
				$cur_type = "number";
				$cur_c_type = "int";
			}
			elsif ($1 eq "step_button") {
				$cur_type = "number";
				$cur_c_type = "int";
			}
			elsif ($1 eq "radio_button") {
				$cur_type = "number";
				$cur_c_type = "int";
			}
			elsif ($1 eq "analog_knob" 
			    or $1 eq "zero_snap_knob") {
				$cur_type = "number";
				$cur_c_type = "$fp_type";
			}
			elsif ($1 eq "number") {
				$cur_type = "number";
				$cur_c_type = "$fp_type";
			}
			elsif ($1 eq "pitch_wheel") {
				$cur_type = "number";
				$cur_c_type = "$fp_type";
			}
			elsif ($1 eq "sequence_fader") {
				$cur_type = "number";
				$cur_c_type = "$fp_type";
			}
			elsif ($1 eq "sequence_meter") {
				$cur_type = "number";
				$cur_c_type = "$fp_type";
			}
			elsif ($1 eq "device_name"
			    || $1 eq "patch_browse_group"
			    || $1 eq "patch_name"
				|| $1 eq "audio_input_socket"
				|| $1 eq "audio_output_socket"
				|| $1 eq "cv_input_socket"
				|| $1 eq "cv_trim_knob"
				|| $1 eq "cv_output_socket"
				|| $1 eq "placeholder"
			    || $1 eq "up_down_button"
                || $1 eq "custom_display") {
				$cur_type = $1;
			}
			else {
				error("gui object $1 is not supported\n");
			}
		}
		if ($line =~ /ui_group\s*=\s*"([\w\s]*)"/) {
			$cur_ui_group = $1;
			push @ui_group_keys, $cur_ui_group;
			@{$ui_groups{$cur_ui_group}} = ();	
		}
		if ($line =~ /-- LCD/) {
			$lcd = true;
		}
	}
	else {
		if ($line =~ /display_function\s*=\s*"(\w+)"/ and $cur_type eq "custom_display") {
			$display_function = $1;
		}
		if (($line =~ /\/custom_properties/ or $line =~ /\/transport/) and $cur_type eq "custom_display") {
			$line =~ /"\/(\w+\/\w+)"/;
			push @display_properties, $1;
		}
		if ($line =~ /value\s*=\s*"\/custom_properties\/(\w*)"/ and $scope eq 3) {
			$cur_property = $1;
			if ($cur_type =~ /cv_input/) {
				push @{$cv_inputs{$cur_cv_input}{properties}}, $cur_property;
				$properties{$cur_property}{cv_property} = true;
			}
			elsif (!$properties{$cur_property}) {
				push @property_keys, $cur_property;
				push @{$ui_groups{$cur_ui_group}}, $cur_property;
				$properties{$cur_property}{type} = $cur_type;
				$properties{$cur_property}{c_type} = $cur_c_type;
				$cur_type = "";
				$cur_c_type = "";
				@{$properties{$cur_property}{ui_selector}} = ();
			}
		}
		if ($line =~ /^\s*"\/custom_properties\/(\w*)"/ and $scope eq 4) {
            if ($cur_type ne "custom_display") {
                $cur_property = $1;
                if (!$properties{$cur_property}) {
                    push @property_keys, $cur_property;
                    push @{$ui_groups{$cur_ui_group}}, $cur_property;
                    $properties{$cur_property}{type} = $cur_type;
                    $properties{$cur_property}{c_type} = $cur_c_type;
                    @{$properties{$cur_property}{ui_selector}} = ();
                }
            }
		}
		if ($line =~ /socket\s*=\s*"\/audio_inputs\/(\w*)"/) {
			if ($cur_type ne "audio_input_socket") {
				error("$1 is not an audio_input_socket\n");
			}
			$cur_audio_input = $1;
			if (!$audio_inputs{$cur_audio_input}) {
				push @audio_input_keys, $cur_audio_input;
				$audio_inputs{$cur_audio_input}{type} = $cur_type;
			}
		}
		if ($line =~ /socket\s*=\s*"\/audio_outputs\/(\w*)"/) {
			if ($cur_type ne "audio_output_socket") {
				error("$1 is not an audio_output_socket\n");
			}
			$cur_audio_output = $1;
			if (!$audio_outputs{$cur_audio_output}) {
				push @audio_output_keys, $cur_audio_output;
				$audio_outputs{$cur_audio_output}{type} = $cur_type;
			}
		}
		if ($line =~ /socket\s*=\s*"\/cv_inputs\/(\w*)"/) {
			if ($cur_type ne "cv_input_socket" and $cur_type ne "cv_trim_knob") {
				error("$1 is not a cv_input_socket\n");
			}
			$cur_cv_input = $1;
			if (!$cv_inputs{$cur_cv_input}) {
				push @cv_input_keys, $cur_cv_input;
				$cv_inputs{$cur_cv_input}{type} = $cur_type;
			}
		}
		if ($line =~ /socket\s*=\s*"\/cv_outputs\/(\w*)"/) {
			if ($cur_type ne "cv_output_socket") {
				error("$1 is not a cv_output_socket\n");
			}
			$cur_cv_output = $1;
			if (!$cv_outputs{$cur_cv_output}) {
				push @cv_output_keys, $cur_cv_output;
				$cv_outputs{$cur_cv_output}{type} = $cur_type;
			}
		}
		if ($line =~ /-- ui_name\s*=\s*"([\w\s\/+-]*)"/) {
			if (length($1) > 64) {
				error("\"$1\" is longer than 64 characters\n"); 
			}
			my $ui_name = $1;
			if ($cur_type =~ /audio_input/) {
				$audio_inputs{$cur_audio_input}{ui_name} = $ui_name;
			}
			elsif ($cur_type =~ /audio_output/) {
				$audio_outputs{$cur_audio_output}{ui_name} = $ui_name;
			}
			elsif ($cur_type =~ /cv_input/) {
				$cv_inputs{$cur_cv_input}{ui_name} = $ui_name;
			}
			elsif ($cur_type =~ /cv_output/) {
				$cv_outputs{$cur_cv_output}{ui_name} = $ui_name;
			}
			else {
				$properties{$cur_property}{ui_name} = $ui_name;
			}
		}
		if ($line =~ /-- internal_name\s*=\s*"([\w\s\/+-]*)"/) {
			$properties{$cur_property}{internal_name} = $1;		
		}
		if ($line =~ /-- short_ui_name\s*=\s*"([\w\s\/+-]*)"/) {
			if (length($1) > 8) {
				error("\"$1\" is longer than 8 characters\n");
			}
			$properties{$cur_property}{short_ui_name} = $1;
		}
		if ($line =~ /-- shortest_ui_name\s*=\s*"([\w\s\/+-]*)"/) {
			if (length($1) > 4) {
				error("\"$1\" is longer than 4 characters\n");
			}
			$properties{$cur_property}{shortest_ui_name} = $1;
		}
		if ($line =~ /-- default\s*=\s*([\w.]*)/) {
			$properties{$cur_property}{default} = $1;
		}
		if ($line =~ /-- ui_selector_text\s*=\s*"([\w\s\-\/'.+:]*)"/) {
			push @{$properties{$cur_property}{ui_selector}}, $1;
			$properties{$cur_property}{c_type} = "int";
		}
		if ($line =~ /-- stepped\s*=\s*true/) {
			$properties{$cur_property}{c_type} = "int";
		}
		if ($line =~ /-- min\s*=\s*([.\w-]*)/) {
			$properties{$cur_property}{min} = $1;
		}
		if ($line =~ /-- max\s*=\s*([.\w-]*)/) {
			$properties{$cur_property}{max} = $1;
		}
		if ($line =~ /-- decimals\s*=\s*([\w-]*)/) {
			$properties{$cur_property}{decimals} = $1;
		}
		if ($line =~ /-- data_to_gui\s*=\s*(.*)/) {
			$properties{$cur_property}{data_to_gui} = $1;
		}
		if ($line =~ /-- gui_to_data\s*=\s*(.*)/) {
			$properties{$cur_property}{gui_to_data} = $1;
		}
		if ($line =~ /-- units\s*=\s*"([\w%]*)"/) {
			$properties{$cur_property}{units} = $1;
		}
		if ($line =~ /-- ui_type\s*=\s*(\w*)/) {
			$properties{$cur_property}{ui_type} = $1;
		}
		if ($line =~ /-- crossfade\s*=\s*([0-9.]*)\s*ms/) {
			$properties{$cur_property}{crossfade} = 1000/$1;
		}
		if ($line =~ /-- iir\s*=\s*([0-9.]*)/) {
			my $iir = $1;
			if ($cur_type =~ /cv_input/) {
				$cv_inputs{$cur_cv_input}{iir} = $iir;
			}
			else {
				$properties{$cur_property}{iir} = $iir;
			}
		}
		if ($line =~ /-- rt_owner\s*=\s*true/) {
			$properties{$cur_property}{rt_owner} = true;
		}
		if ($line =~ /-- performance\s*=\s*(\w*)/) {
			$properties{$cur_property}{type} = "performance_$1";
			$properties{$cur_property}{performance} = true;
		}
		if ($line =~ /-- midi_cc\s*=\s*(\d*)/) {
			$properties{$cur_property}{midi_cc} = $1;
			$specified_ccs{$1} = true;
		}
		if ($line =~ /-- midi_cc\s*=\s*none/i) {
			$properties{$cur_property}{midi_cc} = "none";
		}
		if ($line =~ /-- routing_target\s*=\s*(\w+)/i) {
			if ($cur_type eq "cv_input_socket") {
				$cv_inputs{$cur_cv_input}{routing_target} = $1;
			}
			elsif ($cur_type eq "cv_output_socket") {
				$cv_outputs{$cur_cv_output}{routing_target} = $1;
			}
			elsif ($cur_type eq "audio_output_socket") {
				$audio_outputs{$cur_audio_output}{routing_target} = $1;
			}
		}
	}
	my @characters = split(//, $line);
	foreach my $char (@characters) {
		if ($char eq "{") {
			$scope++;
		}
		elsif ($char eq "}") {
			$scope--;
		}  
	}
}

# scan dsp
scan_dsp();

if (-e $hdgui_lua and -e $main_cpp and (stat($hdgui_lua))[9] <= (stat($main_cpp))[9] and (stat($0))[9] <= (stat($main_cpp))[9]) {
	print "Generation up to date\n";
	exit 0;
}

print "Generating...\n";

my $space4 = "    ";
my $space8 = "        ";
my $space12 = "            ";
my $space16 = "                ";

# Generate Motherboard Def
my @mbd = ();

push @mbd, "-- $project_name Properties Script";
push @mbd, "-- Copyright 2013 Blamsoft, Inc.";
push @mbd, "format_version = \"1.0\"";
push @mbd, "";

# custom properties
my $property_tag = 200;

push @mbd, "custom_properties = jbox.property_set{";
push @mbd, "    document_owner = {";
push @mbd, "        properties = {";

custom_properties("document_owner");

push @mbd, '        },';
push @mbd, '    },';
push @mbd, '    rtc_owner = {';
push @mbd, '        properties = {';
push @mbd, $space12.'instance = jbox.native_object{';
push @mbd, $space16."property_tag = $property_tag,";
$property_tag++;
push @mbd, $space16.'default = {"Instance", {}}';
push @mbd, $space12.'},';
push @mbd, '        }';
push @mbd, '    },';
push @mbd, '    rt_owner = {';
push @mbd, '        properties = {';

custom_properties("rt_owner");

push @mbd, '        }';
push @mbd, '    }';
push @mbd, '}';
push @mbd, '';

sub custom_properties {
	foreach my $cur_property (@property_keys) {
		if ($cur_property =~ /builtin_/) {
			next;
		}
		if ($_[0] eq "document_owner" and $properties{$cur_property}{rt_owner}) {
			next;
		}
		if ($_[0] eq "rt_owner" and !$properties{$cur_property}{rt_owner}) {
			next;
		}
		if (@{$properties{$cur_property}{ui_selector}} eq 2) {
			$properties{$cur_property}{type} = "boolean";
		}
		push @mbd, $space12."$cur_property = jbox.$properties{$cur_property}{type}\{";
		push @mbd, $space16."property_tag = $property_tag,";
		if ($properties{$cur_property}{type} eq "number") { 
			if (length($properties{$cur_property}{default})) {
                if ($properties{$cur_property}{c_type} eq "int") {
					my $default;
					if ($properties{$cur_property}{min}) {
						$default = $properties{$cur_property}{default} - $properties{$cur_property}{min};
					}
					else {
						$default = $properties{$cur_property}{default};
					}
                    push @mbd, $space16."default = $default,";             
                }
                elsif ($properties{$cur_property}{data_to_gui}) {
					my $default = $properties{$cur_property}{default};
					push @mbd, $space16."default = $default,";
				}
				elsif ($properties{$cur_property}{ui_type} eq "ui_percent") {
					my $default = $properties{$cur_property}{default};
					push @mbd, $space16."default = $default,";
				}
				else {
                    my $range = $properties{$cur_property}{max} - $properties{$cur_property}{min};
                    my $value = $properties{$cur_property}{default}- $properties{$cur_property}{min};
                    my $default = $value/$range;
                    push @mbd, $space16."default = $default,";
                }
			}
			else {
				push @mbd, $space16."default = 0,";
			}
		}
		if ($properties{$cur_property}{type} eq "boolean") { 
			if ($properties{$cur_property}{default}) {
				if ($properties{$cur_property}{default} ne "false") {
					$properties{$cur_property}{default} = "true";	
				}
				push @mbd, $space16."default = $properties{$cur_property}{default},";
			}
			else {
				push @mbd, $space16."default = false,";
			}
		}
		if (@{$properties{$cur_property}{ui_selector}}) {
			my $steps = @{$properties{$cur_property}{ui_selector}};
			if ($steps > 2) {
				push @mbd, $space16."steps = ".@{$properties{$cur_property}{ui_selector}}.",";
			}
		}
		if ($properties{$cur_property}{ui_name}) {
			push @mbd, $space16."ui_name = jbox.ui_text(\"$properties{$cur_property}{ui_name}\"),";
		}
		else {
			#error("$cur_property has no ui_name\n");
		}
		if ($properties{$cur_property}{max}) {
			if ($properties{$cur_property}{c_type} eq "int") { 
				my $steps = $properties{$cur_property}{max}-$properties{$cur_property}{min}+1; 
				push @mbd, $space16."steps = $steps,";
			}
			my $decimals = 0;
			if ($properties{$cur_property}{decimals}) {
				$decimals = $properties{$cur_property}{decimals};
			}
			push @mbd, $space16.'ui_type = jbox.ui_linear{';
			push @mbd, $space16."    min = $properties{$cur_property}{min},";
			push @mbd, $space16."    max = $properties{$cur_property}{max},";
			push @mbd, $space16."    units = {";
			my $units = "";
			if ($properties{$cur_property}{units}) {
				$units = " $properties{$cur_property}{units}";
			}
			push @mbd, $space16."        {min_value=0, unit = {template=jbox.ui_text(\"^0$units\"), base=1, default=true}, decimals=$decimals},";
			push @mbd, $space16."    },";
			push @mbd, $space16."},";
		}	
		if (@{$properties{$cur_property}{ui_selector}}) {
			push @mbd, $space16."ui_type = jbox.ui_selector{";
			foreach my $selector_text (@{$properties{$cur_property}{ui_selector}}) {
				push @mbd, $space16.'    jbox.ui_text("'.$selector_text.'"),';
			}
			push @mbd, $space16."},";
		}
		if ($properties{$cur_property}{type} eq "boolean") {
			if (!@{$properties{$cur_property}{ui_selector}}) {
				push @mbd, $space16.'ui_type = jbox.ui_selector{jbox.ui_text("Off"), jbox.ui_text("On")},';
			}
		}
		if ($properties{$cur_property}{gui_to_data}) {
			push @mbd, $space16.'ui_type = jbox.ui_nonlinear({';
			push @mbd, $space16.'    data_to_gui = function(data_value)';
			push @mbd, $space16."        return $properties{$cur_property}{data_to_gui};";
			push @mbd, $space16.'    end,';
			push @mbd, $space16.'    gui_to_data = function(gui_value)';
			push @mbd, $space16."        return $properties{$cur_property}{gui_to_data};";
			push @mbd, $space16.'    end,';
			push @mbd, $space16.'    units = {';
			my $decimals = $properties{$cur_property}{decimals};
			unless ($decimals) {
				$decimals = 0;
			}
			if ($properties{$cur_property}{units}) {
				push @mbd, $space16."        {unit = {template = jbox.ui_text(\"^0 $properties{$cur_property}{units}\"), base=1, default=true}, decimals=$decimals}";
			}
			else {
				push @mbd, $space16."        {unit = {template = jbox.ui_text(\"^0\"), base=1, default=true}, decimals=$decimals}";
			}
			push @mbd, $space16.'    },';
			push @mbd, $space16."})";

		}
		if ($properties{$cur_property}{ui_type} and $properties{$cur_property}{ui_type} eq "ui_percent") {
			push @mbd, $space16.'ui_type = jbox.ui_percent(),';
		}
		push @mbd, $space12."\},";
		$property_tag++;
	}
}

# midi implementation chart
push @mbd, 'midi_implementation_chart = {';
push @mbd, '    midi_cc_chart = {';

my %reserved_ccs = ();
$reserved_ccs{0} = true; # Bank select MSB
$reserved_ccs{1} = true; # Mod wheel
$reserved_ccs{2} = true; # Breath control
$reserved_ccs{3} = true; # <internal>
$reserved_ccs{6} = true; # Data entry MSB
$reserved_ccs{9} = true; # <internal>
$reserved_ccs{11} = true; # Expression
$reserved_ccs{32} = true; # Bank select LSB
$reserved_ccs{38} = true; # Data entry LSB
$reserved_ccs{64} = true; # Sustain
$reserved_ccs{96} = true; # <internal>
$reserved_ccs{97} = true; # <internal>
$reserved_ccs{98} = true; # <internal>
$reserved_ccs{99} = true; # <internal>
$reserved_ccs{100} = true; # <internal>
$reserved_ccs{101} = true; # <internal>
$reserved_ccs{120} = true; # Channel mode message
$reserved_ccs{121} = true; # Channel mode message
$reserved_ccs{122} = true; # Channel mode message
$reserved_ccs{123} = true; # Channel mode message
$reserved_ccs{124} = true; # Channel mode message
$reserved_ccs{125} = true; # Channel mode message
$reserved_ccs{126} = true; # Channel mode message
$reserved_ccs{127} = true; # Channel mode message

my $cc = 12; # !!! Legacy
foreach my $cur_property (@property_keys) {
	if ($cur_property =~ /builtin_/ or $properties{$cur_property}{rt_owner} or $properties{$cur_property}{performance}) {
		next;
	}
	my $specified_cc = $properties{$cur_property}{midi_cc};
	if ($specified_cc) {
		if ($specified_cc eq "none") {
			next;
		}
		while ($reserved_ccs{$specified_cc}) {
			$specified_cc++;
			while ($specified_ccs{$specified_cc}) {
				$specified_cc++;
			}
		}
		push @mbd, "        [$specified_cc]  = \"/custom_properties/$cur_property\",";
		$reserved_ccs{$specified_cc} = true;
	}
}
foreach my $cur_property (@property_keys) {
	if ($cur_property =~ /builtin_/ or $properties{$cur_property}{rt_owner} or $properties{$cur_property}{performance}) {
		next;
	}
	my $specified_cc = $properties{$cur_property}{midi_cc};
	if (!$specified_cc) {
		while ($reserved_ccs{$cc}) {
			$cc++;
		}
		push @mbd, "        [$cc]  = \"/custom_properties/$cur_property\",";
		$reserved_ccs{$cc} = true;
	}
}

push @mbd, '    }';
push @mbd, '}';
push @mbd, '';

# remote implementation chart
push @mbd, 'remote_implementation_chart = {';

foreach my $cur_property (@property_keys) {
	if ($cur_property =~ /builtin_/ or $properties{$cur_property}{rt_owner} or $properties{$cur_property}{performance}) {
		next;
	}
	if ($properties{$cur_property}{midi_cc} and $properties{$cur_property}{midi_cc} eq "none") {
		next;
	}
	my $n1;
	if ($properties{$cur_property}{internal_name}) {
		$n1 = $properties{$cur_property}{internal_name};
	}
	else {
		$n1 = $properties{$cur_property}{ui_name};	
	}
	my $n2 = $properties{$cur_property}{short_ui_name};
	my $n3 = $properties{$cur_property}{shortest_ui_name};
	if ($n1 and $n2 and $n3) { 
		push @mbd, "    [\"/custom_properties/$cur_property\"] = { internal_name = \"$n1\", short_ui_name = jbox.ui_text(\"$n2\"), shortest_ui_name = jbox.ui_text(\"$n3\")},";
	}
	else {
		error("$cur_property is missing a ui name\n");
	}
}

push @mbd, '}';
push @mbd, '';

# UI Groups
push @mbd, 'ui_groups = {';

foreach my $cur_ui_group (@ui_group_keys) {
	if ($cur_ui_group eq "none") {
		next;
	}
	push @mbd, '    {';
	push @mbd, "        ui_name = jbox.ui_text(\"$cur_ui_group\"),";
	push @mbd, '        properties = {';
	foreach my $cur_property (@{$ui_groups{$cur_ui_group}}) {
		if ($properties{$cur_property}{midi_cc} and $properties{$cur_property}{midi_cc} eq "none") {
			next;
		}
		push @mbd, $space12."\"/custom_properties/$cur_property\",";
	}
	push @mbd, '        }';
	push @mbd, '    },';
}

push @mbd, '}';
push @mbd, '';

# Audio Inputs
push @mbd, 'audio_inputs = {';

foreach my $cur_audio_input (@audio_input_keys) {
	push @mbd, "    $cur_audio_input = jbox.audio_input{";
	if ($audio_inputs{$cur_audio_input}{ui_name}) {
		push @mbd, "        ui_name = jbox.ui_text(\"$audio_inputs{$cur_audio_input}{ui_name}\")";
	}
	else {
		error("Audio input $cur_audio_input is missing ui_name\n");
	}
	push @mbd, '    },';
}

push @mbd, '}';
push @mbd, '';

# Audio Outputs
push @mbd, 'audio_outputs = {';

foreach my $cur_audio_output (@audio_output_keys) {
	push @mbd, "    $cur_audio_output = jbox.audio_output{";
	if ($audio_outputs{$cur_audio_output}{ui_name}) {
		push @mbd, "        ui_name = jbox.ui_text(\"$audio_outputs{$cur_audio_output}{ui_name}\")";
	}
	else {
		error("Audio output $cur_audio_output is missing ui_name\n");
	}
	push @mbd, '    },';
}

push @mbd, '}';
push @mbd, '';

# CV Inputs
push @mbd, 'cv_inputs = {';

foreach my $cur_cv_input (@cv_input_keys) {
	push @mbd, "    $cur_cv_input = jbox.cv_input{";
	if ($cv_inputs{$cur_cv_input}{ui_name}) {
		push @mbd, "        ui_name = jbox.ui_text(\"$cv_inputs{$cur_cv_input}{ui_name}\")";
	}
	else {
		error("CV input $cur_cv_input is missing ui_name\n");
	}
	push @mbd, '    },';
}

push @mbd, '}';
push @mbd, '';

# CV Outputs
push @mbd, 'cv_outputs = {';

foreach my $cur_cv_output (@cv_output_keys) {
	push @mbd, "    $cur_cv_output = jbox.cv_output{";
	if ($cv_outputs{$cur_cv_output}{ui_name}) {
		push @mbd, "        ui_name = jbox.ui_text(\"$cv_outputs{$cur_cv_output}{ui_name}\")";
	}
	else {
		error("CV output $cur_cv_output is missing ui_name\n");
	}
	push @mbd, '    },';
}

push @mbd, '}';
push @mbd, '';

# Routing
unless ($device_type eq "helper") {
	if (@audio_input_keys and $device_type eq "creative_fx" or $device_type eq "studio_fx") {
		push @mbd, 'jbox.add_stereo_audio_routing_pair{';
		push @mbd, "    left = \"/audio_inputs/$audio_input_keys[0]\",";
		push @mbd, "    right = \"/audio_inputs/$audio_input_keys[1]\",";
		push @mbd, '}';
		push @mbd, '';
	}
	
    if (@audio_output_keys and $audio_output_keys[0] =~ /left/ and $audio_output_keys[1] =~ /right/) {
        push @mbd, 'jbox.add_stereo_audio_routing_pair{';
        push @mbd, "    left = \"/audio_outputs/$audio_output_keys[0]\",";
        push @mbd, "    right = \"/audio_outputs/$audio_output_keys[1]\",";
        push @mbd, '}';
        push @mbd, '';
    }
	
	if (@audio_input_keys and $device_type eq "creative_fx" or $device_type eq "studio_fx") {
		push @mbd, 'jbox.add_stereo_effect_routing_hint{';
		push @mbd, '    type = "true_stereo",';
		push @mbd, "    left_input = \"/audio_inputs/$audio_input_keys[0]\",";
		push @mbd, "    right_input = \"/audio_inputs/$audio_input_keys[1]\",";
		push @mbd, "    left_output = \"/audio_outputs/$audio_output_keys[0]\",";
		push @mbd, "    right_output = \"/audio_outputs/$audio_output_keys[1]\",";
		push @mbd, '}';
		push @mbd, '';
	}
	elsif (@audio_output_keys and $audio_output_keys[0] =~ /left/ and $audio_output_keys[1] =~ /right/) {
		push @mbd, 'jbox.add_stereo_instrument_routing_hint{';
		push @mbd, "    left_output = \"/audio_outputs/$audio_output_keys[0]\","; 
		push @mbd, "    right_output = \"/audio_outputs/$audio_output_keys[1]\",";
		push @mbd, '}';
		push @mbd, '';
	}
	
	if (@audio_input_keys and $device_type eq "creative_fx" or $device_type eq "studio_fx") {
		push @mbd, 'jbox.add_stereo_audio_routing_target{';
		push @mbd, '    signal_type = "normal",';
		push @mbd, "    left = \"/audio_inputs/$audio_input_keys[0]\",";
		push @mbd, "    right = \"/audio_inputs/$audio_input_keys[1]\",";
		push @mbd, '    auto_route_enable = true,';
		push @mbd, '}';
		push @mbd, '';
	}
	if (@audio_output_keys and $device_type eq "creative_fx" or $device_type eq "studio_fx") {
        push @mbd, 'jbox.add_stereo_audio_routing_target{';
        push @mbd, '    signal_type = "normal",';
        push @mbd, "    left = \"/audio_outputs/$audio_output_keys[0]\",";
        push @mbd, "    right = \"/audio_outputs/$audio_output_keys[1]\",";
        push @mbd, '    auto_route_enable = true,';
        push @mbd, '}';
        push @mbd, '';
    }
	
	if (@audio_input_keys) {
		push @mbd, 'jbox.set_effect_auto_bypass_routing {';
		my $i = 0;
		foreach my $audio_output (@audio_output_keys) {
			push @mbd, "    {\"/audio_inputs/$audio_input_keys[$i]\", \"/audio_outputs/$audio_output_keys[$i]\"},";
			$i++;
		}
		push @mbd, '}';
		push @mbd, '';
	}
}

foreach my $cur_cv_input (@cv_input_keys) {
	my $routing_target = $cv_inputs{$cur_cv_input}{routing_target};
	if ($routing_target) {
		push @mbd, 'jbox.add_cv_routing_target{';
		push @mbd, "    signal_type = \"$routing_target\",";
		push @mbd, "    path = \"/cv_inputs/$cur_cv_input\",";
		push @mbd, '    auto_route_enable = true';
		push @mbd, '}';
	}
}

foreach my $cur_cv_output (@cv_output_keys) {
	my $routing_target = $cv_outputs{$cur_cv_output}{routing_target};
	if ($routing_target) {
		push @mbd, 'jbox.add_cv_routing_target{';
		push @mbd, "    signal_type = \"$routing_target\",";
		push @mbd, "    path = \"/cv_outputs/$cur_cv_output\",";
		push @mbd, '    auto_route_enable = true';
		push @mbd, '}';
	}
}

foreach my $cur_audio_output (@audio_output_keys) {
	my $routing_target = $audio_outputs{$cur_audio_output}{routing_target};
	if ($routing_target) {
		push @mbd, 'jbox.add_mono_instrument_routing_hint{';
		push @mbd, "    $routing_target = \"/audio_outputs/$cur_audio_output\",";
		push @mbd, '}';
	} 
}

open (MYFILE, ">$motherboard_def_lua");
foreach my $line (@mbd) {
	print MYFILE $line."\n";
}
print MYFILE "\n";
close MYFILE;

# Generate Texts
my @texts = ();
my %dictionary = (); 

push @texts, "-- $project_name English Language Script";
push @texts, "-- Copyright 2013 Blamsoft, Inc.";
push @texts, 'format_version = "1.0"';
push @texts, '';

push @texts, 'texts = {';

foreach my $cur_property (@property_keys) {
	if ($cur_property =~ /builtin_/) {
		next;
	}
	my $units = $properties{$cur_property}{units};
	if ($units and !$dictionary{"^0 $units"}) {
		push @texts, "    [\"^0 $units\"] = \"^0 $units\",";
		$dictionary{"^0 $units"} = true;
	}
    if (!$units and $properties{$cur_property}{c_type} eq $fp_type) {
        if (!$dictionary{"^0"}) {
  			push @texts, "    [\"^0\"] = \"^0\",";
			$dictionary{"^0"} = true;          
        }        
    }
    if ($properties{$cur_property}{type} eq "boolean") {
        if (!$dictionary{"Off"}) {
  			push @texts, "    [\"Off\"] = \"Off\",";
			$dictionary{"Off"} = true;          
        }
        if (!$dictionary{"On"}) {
  			push @texts, "    [\"On\"] = \"On\",";
			$dictionary{"On"} = true;          
        }
    }
	my $n1 = $properties{$cur_property}{ui_name};
	my $n2 = $properties{$cur_property}{short_ui_name};
	my $n3 = $properties{$cur_property}{shortest_ui_name};
	if ($n1 and $dictionary{$n1}) { 
		error("$n1 is not unique\n");
	}
	#if ($n2 and $dictionary{$n2}) { 
	#	error("$n2 is not unique\n");
	#}
	#if ($n3 and $dictionary{$n3}) { 
	#	error("$n3 is not unique\n");
	#}
	if ($n1 and !$dictionary{$n1}) {
		push @texts, "    [\"$n1\"] = \"$n1\",";
		$dictionary{$n1} = true;
	}
	if ($n2 and !$dictionary{$n2}) {
		push @texts, "    [\"$n2\"] = \"$n2\",";
		$dictionary{$n2} = true;
	}
	if ($n3 and !$dictionary{$n3}) {
		push @texts, "    [\"$n3\"] = \"$n3\",";
		$dictionary{$n3} = true;
	}
	foreach my $selector_text (@{$properties{$cur_property}{ui_selector}}) {
		if (!$dictionary{$selector_text}) {
			push @texts, "    [\"$selector_text\"] = \"$selector_text\",";
			$dictionary{$selector_text} = true;
		}
	}
}

foreach my $cur_ui_group (@ui_group_keys) {
	if ($cur_ui_group eq "none") {
		next;
	}
	if (!$dictionary{$cur_ui_group}) {
		push @texts, "    [\"$cur_ui_group\"] = \"$cur_ui_group\",";
		$dictionary{$cur_ui_group} = true;
	}
}

foreach my $cur_audio_input (@audio_input_keys) {
	my $ui_name = $audio_inputs{$cur_audio_input}{ui_name};
	if ($ui_name and !$dictionary{$ui_name}) {
		push @texts, "    [\"$ui_name\"] = \"$ui_name\",";
		$dictionary{$ui_name} = true;
	}
}

foreach my $cur_audio_output (@audio_output_keys) {
	my $ui_name = $audio_outputs{$cur_audio_output}{ui_name};
	if ($ui_name and !$dictionary{$ui_name}) {
		push @texts, "    [\"$ui_name\"] = \"$ui_name\",";
		$dictionary{$ui_name} = true;
	}
}

foreach my $cur_cv_input (@cv_input_keys) {
	my $ui_name = $cv_inputs{$cur_cv_input}{ui_name};
	if ($ui_name and !$dictionary{$ui_name}) {
		push @texts, "    [\"$ui_name\"] = \"$ui_name\",";
		$dictionary{$ui_name} = true;
	}
}

foreach my $cur_cv_output (@cv_output_keys) {
	my $ui_name = $cv_outputs{$cur_cv_output}{ui_name};
	if ($ui_name and !$dictionary{$ui_name}) {
		push @texts, "    [\"$ui_name\"] = \"$ui_name\",";
		$dictionary{$ui_name} = true;
	}
}

push @texts, '}';

unless (open (MYFILE, ">$texts_lua")){
	error("Could not create $texts_lua");
	exit 1;
}
foreach my $line (@texts) {
	print MYFILE $line."\n";
}
print MYFILE "\n";
close MYFILE;

system("sanity.pl -e");
if ($? ne 0) {
	error("Sanity Check Failed\n");
}
else {
	print "Sanity Check Passed!\n";
}

# Generate Properties.h
my @data_class = ();
my @constructor = ();

push @data_class, "// $project_name Properties";
push @data_class, "// Copyright 2013 Blamsoft, Inc.";

my @members;

# create defines
for (my $i = 0; $i < @audio_input_keys; $i++) {
    my $text = $audio_input_keys[$i];
    $text =~ s/(\w)/\U$1/g;
    push @data_class, "#define $text $i";
}
for (my $i = 0; $i < @audio_output_keys; $i++) {
    my $text = $audio_output_keys[$i];
    $text =~ s/(\w)/\U$1/g;
    push @data_class, "#define $text $i";
}

foreach my $cur_property (@property_keys) {
	if ($properties{$cur_property}{rt_owner}) {
		next;
	}
	my $i = 0;
	if (@{$properties{$cur_property}{ui_selector}}) {
		my $min_text = "$cur_property\_min";
		$min_text =~ s/builtin_//;
		$min_text =~ s/(\w)/\U$1/g;
		push @data_class, "#define $min_text 0";
		my $max_text = "$cur_property\_max";
		$max_text =~ s/builtin_//;
		$max_text =~ s/(\w)/\U$1/g;
		my $max = @{$properties{$cur_property}{ui_selector}} - 1;
		push @data_class, "#define $max_text $max";
	}
	foreach my $selector_text (@{$properties{$cur_property}{ui_selector}}) {
		my $text = "$cur_property\_$selector_text";
		$text =~ s/builtin_//;
		$text =~ s/'//g;
		$text =~ s/\//_/g;
		$text =~ s/ \+ /_/g;
		$text =~ s/ /_/g;
		$text =~ s/\+/_/g;
		$text =~ s/\-/MINUS/g;
		$text =~ s/\.//g;
		$text =~ s/(\w)/\U$1/g; 
		push @data_class, "#define $text $i";
		$i++;
	}
	my $min = $properties{$cur_property}{min};
	if ($min) {
		my $text = "$cur_property\_min";
		$text =~ s/(\w)/\U$1/g; 
		push @data_class, "#define $text $min";
	}
	my $max = $properties{$cur_property}{max};
	if ($max) {
		my $text = "$cur_property\_max";
		$text =~ s/(\w)/\U$1/g; 
		push @data_class, "#define $text $max";
	}
}
push @data_class, '';
push @data_class, 'class data_t {';
push @data_class, 'private:';
push @data_class, '    int counter;';
push @data_class, 'public:';
push @data_class, '    // environment';
push @data_class, '    int master_tune;';
push @members, "master_tune";
push @data_class, "    $fp_type master_tune_value;";
push @members, "master_tune_value";
push @data_class, '    int system_sample_rate;';
push @members, "system_sample_rate";
push @data_class, '    // transport';
push @data_class, "    $fp_type tempo;";
push @members, "tempo";
push @data_class, '    // custom_properties';
push @constructor, $space8.'// custom_properties';

foreach my $cur_property (@property_keys) {
	if ($properties{$cur_property}{rt_owner}) {
		next;
	}
	if ($properties{$cur_property}{c_type}) {
		my $name = $cur_property;
		$name =~ s/builtin_//;
		push @data_class, "    $properties{$cur_property}{c_type} $name;";
		if ($properties{$cur_property}{c_type} eq "$fp_type") {
			push @constructor, $space8."$name(0.0),";
		}
		elsif ($properties{$cur_property}{c_type} eq "bool") {
			push @constructor, $space8."$name(false),";
		}
		else {
			push @constructor, $space8."$name(0),";
		}
 		push @members, $name;
	}
	else {
		error("$cur_property has no c_type\n");
	}
}

push @data_class, '    // connections';
push @constructor, $space8.'// connections';

foreach my $cur_audio_input (@audio_input_keys) {
	push @data_class, "    bool $cur_audio_input"."_connected;";
	push @members, $cur_audio_input."_connected";
	push @constructor, $space8."$cur_audio_input"."_connected(false),"; 
}
foreach my $cur_audio_output (@audio_output_keys) {
	push @data_class, "    bool $cur_audio_output"."_connected;";
	push @members, $cur_audio_output."_connected";
	push @constructor, $space8."$cur_audio_output"."_connected(false),"; 
}
foreach my $cur_cv_input (@cv_input_keys) {
	push @data_class, "    bool $cur_cv_input"."_connected;";
	push @members, $cur_cv_input."_connected";
	push @constructor, $space8."$cur_cv_input"."_connected(false),";
}
foreach my $cur_cv_output (@cv_output_keys) {
	push @data_class, "    bool $cur_cv_output"."_connected;";
	push @members, $cur_cv_output."_connected";
	push @constructor, $space8."$cur_cv_output"."_connected(false),";
}

push @data_class, '    // cv in values';
push @constructor, $space8.'// cv in values';

foreach my $cur_cv_input (@cv_input_keys) {
	push @data_class, "    $fp_type $cur_cv_input"."_value;";
	push @members, $cur_cv_input."_value";
	push @constructor, $space8.$cur_cv_input."_value(0.0),";
}

push @data_class, '    // processed values';
push @constructor, $space8.'// processed values';

my %processed = ();
foreach my $cur_property (@property_keys) {
	my $_with_cv = "";
	if ($properties{$cur_property}{cv_property}) {
		$_with_cv = "_with_cv";
	} 
	if ($properties{$cur_property}{rt_owner}) {
		next;
	}
	if ($properties{$cur_property}{iir}) {
		push @data_class, "    $fp_type $cur_property"."$_with_cv\_filtered;";
		push @members, $cur_property."$_with_cv\_filtered";
		push @constructor, $space8."$cur_property"."$_with_cv\_filtered(0.0),";
		$processed{$cur_property} = true;
	}
	if ($properties{$cur_property}{data_to_gui} or $properties{$cur_property}{min} or $properties{$cur_property}{max}) {
		if ($properties{$cur_property}{c_type} eq "int") {
                push @data_class, "    int $cur_property"."$_with_cv\_value;";
                push @members, $cur_property."$_with_cv\_value";
                push @constructor, $space8."$cur_property"."$_with_cv\_value(0),";           
            }
        else {
            push @data_class, "    $fp_type $cur_property"."$_with_cv\_value;";
            push @members, $cur_property."$_with_cv\_value";
            push @constructor, $space8."$cur_property"."$_with_cv\_value(0.0),";
        }
		$processed{$cur_property} = true;
	}
	if ($properties{$cur_property}{data_to_gui} and $properties{$cur_property}{data_to_gui} =~ /pow/) { 
		if ($properties{$cur_property}{iir}) {
			push @data_class, "    $fp_type $cur_property"."$_with_cv\_filtered_prev;";
			push @members, "$cur_property$_with_cv\_filtered_prev";
			push @constructor, $space8."$cur_property"."$_with_cv\_filtered_prev(-1.0),";
		}
		else {
			my $c_type = $properties{$cur_property}{c_type};
			push @data_class, "    $c_type $cur_property"."$_with_cv\_prev;";
			push @members, $cur_property."$_with_cv\_prev";
			if ($c_type eq "$fp_type") {
				push @constructor, $space8."$cur_property"."$_with_cv\_prev(-1.0),";
			}
			elsif ($c_type eq "bool") {
				push @constructor, $space8."$cur_property"."$_with_cv\_prev(false),";
			} 
			else {
				push @constructor, $space8."$cur_property"."$_with_cv\_prev(-1),";
			}
		}
	}
}

foreach my $cur_cv_input (@cv_input_keys) {
	if ($cv_inputs{$cur_cv_input}{iir}) {
		push @data_class, "    $fp_type $cur_cv_input"."_filtered;";
		push @members, $cur_cv_input."_filtered";
		push @constructor, $space8."$cur_cv_input"."_filtered(0.0),";
		$processed{$cur_cv_input} = true;
	}
}

# Create CV Modified Properties
my %cv_applied = ();
foreach my $cv_input (@cv_input_keys) {
	foreach my $cur_property (@{$cv_inputs{$cv_input}{properties}}) {
		if (!$cv_applied{$cur_property}) {
			my $c_type = $properties{$cur_property}{c_type};
			if ($c_type) {
				push @data_class, "    $c_type $cur_property\_with_cv;";
			}
			else {
				error("$cur_property has no c_type\n");
			}
			push @members, $cur_property."_with_cv";
			if ($c_type eq "$fp_type") {
				push @constructor, $space8."$cur_property"."_with_cv(0.0),";
			}
			else {
				push @constructor, $space8."$cur_property"."_with_cv(0),";
			}
			$cv_applied{$cur_property} = true;
		}
	}
}

push @data_class, '    // constructor';
push @data_class, '    data_t(void) :';
push @data_class, '        counter(0),';
push @data_class, '        // environment';
push @data_class, "        master_tune(0),";
push @data_class, "        master_tune_value(0.0),";
push @data_class, "        system_sample_rate(44100),";
push @data_class, '        // transport';
push @data_class, "        tempo(128.0),";
push @data_class, @constructor;
@data_class[@data_class-1] =~ s/,//;
push @data_class, '    {}';
push @data_class, '    // copy';
push @data_class, '    void copy(data_t *newData) {';
foreach my $member (@members) {
	push @data_class, "        $member = newData->$member;";
}
push @data_class, '    }';

push @data_class, '    // tick';
push @data_class, '    void tick(int divider) {';
push @data_class, '        if (counter == 0) {';
push @data_class, '            counter = divider;';
push @data_class, '            counter--;';
push @data_class, '        }';
push @data_class, '        else {';
push @data_class, '            counter--;';
push @data_class, '            return;';
push @data_class, '        }';
# Calculate filtered properties and cv inputs
push @data_class, $space8.'// Calculate filtered properties and ranged values';
foreach my $cur_property (@property_keys) {
	if ($properties{$cur_property}{rt_owner}) {
		next;
	}
	my $_with_cv = "";
	if ($properties{$cur_property}{cv_property}) {
		$_with_cv = "_with_cv";
	} 
	if ($properties{$cur_property}{iir}) {
		my $name = "$cur_property";
		if ($cv_applied{$cur_property}) {
			$name = "$cur_property\_with_cv";
		} 
		my $iir = 1.0 - $properties{$cur_property}{iir};
		push @data_class, $space8."$cur_property$_with_cv\_filtered = ($fp_type)(($iir*($fp_type)system_sample_rate/44100.0)*$name + (1.0 - $iir*($fp_type)system_sample_rate/44100.0)*$cur_property$_with_cv\_filtered);"; 
	}
}
foreach my $cur_cv_input (@cv_input_keys) {
	if ($cv_inputs{$cur_cv_input}{iir}) {
		my $name = "$cur_cv_input\_value";
		my $iir = 1.0 - $cv_inputs{$cur_cv_input}{iir};
		push @data_class, $space8."$cur_cv_input\_filtered = ($fp_type)(($iir*($fp_type)system_sample_rate/44100.0)*$name + (1.0 - $iir*($fp_type)system_sample_rate/44100.0)*$cur_cv_input\_filtered);"; 
	}
}
# Create ranged values
foreach my $cur_property (@property_keys) {
	if ($properties{$cur_property}{rt_owner}) {
		next;
	}
	my $formula;
	if ($properties{$cur_property}{data_to_gui}) {
		$formula = $properties{$cur_property}{data_to_gui};
	}
	elsif ($properties{$cur_property}{min} or $properties{$cur_property}{max}) {
		my $min = $properties{$cur_property}{min};
		my $max = $properties{$cur_property}{max};
		my $range = $max - $min;
		$formula = "$min + $range*data_value"; 
	}
	if ($formula) {
		$formula =~ s/math\.//;
		$formula =~ s/([0-9]\.[0-9])/($fp_type)$1/g;
		my $name = $cur_property;
		if ($properties{$cur_property}{iir}) {
			$formula =~ s/data_value/$name/g;
			my $_with_cv = "";
			if ($properties{$cur_property}{cv_property}) {
				$_with_cv = "_with_cv";
			}
			my $name = "$cur_property$_with_cv\_filtered"; 
			if ($formula =~ /pow/) {
				push @data_class, $space8."if ($name != $name\_prev) {";	
				push @data_class, $space8."    $cur_property$_with_cv\_value = ($fp_type)($formula);";
				push @data_class, $space8."    $name\_prev = $name;";
				push @data_class, $space8."}";					
			}
			else {
				push @data_class, $space8."$cur_property$_with_cv\_value = ($fp_type)($formula);";
			}
		}
	}
}
push @data_class, '    }';
push @data_class, '};';
push @data_class, '';


open (MYFILE, ">$properties_h");
foreach my $line (@data_class) {
	print MYFILE $line."\n";
}
print MYFILE "\n";
close MYFILE;

# Generate Outputs.h
my @outputs_class = ();

push @outputs_class, "// $project_name Outputs";
push @outputs_class, "// Copyright 2013 Blamsoft, Inc.";

@constructor = ();
my @copy_function = ();
push @outputs_class, 'class outputs_t {';
push @outputs_class, 'public:';
push @outputs_class, '    // custom_properties';

foreach my $cur_property (@property_keys) {
	if (!$properties{$cur_property}{rt_owner}) {
		next;
	}
	if ($properties{$cur_property}{c_type}) {
		my $name = $cur_property;
		$name =~ s/builtin_//;
		push @outputs_class, "    $properties{$cur_property}{c_type} $name;";
		if ($properties{$cur_property}{c_type} eq "int") {
			push @constructor, $space8."$name(0),";
		}
		else {
			push @constructor, $space8."$name(0.0),";
		}
		push @copy_function, $space8."$name = newData->$name;";
	}
	else {
		error("$cur_property has no c_type\n");
	}
}

push @outputs_class, '    // cv out values';
foreach my $cur_cv_output (@cv_output_keys) {
	push @outputs_class, "    $fp_type $cur_cv_output;";
	push @constructor, $space8."$cur_cv_output(0.0),";
	push @copy_function, $space8."$cur_cv_output = newData->$cur_cv_output;";
}

push @outputs_class, '    // constructor';
if (@constructor) {
	push @outputs_class, '    outputs_t(void) :';
}
else {
	push @outputs_class, '    outputs_t(void)';	
}
push @outputs_class, @constructor;	
@outputs_class[@outputs_class-1] =~ s/,//;
push @outputs_class, '    {}';

push @outputs_class, '    // copy';
push @outputs_class, '    void copy(outputs_t *newData) {';
foreach my $line (@copy_function) {
	push @outputs_class, $line;
}
push @outputs_class, '    }';

push @outputs_class, '};';
push @outputs_class, '';

open (MYFILE, ">$outputs_h");
foreach my $line (@outputs_class) {
	print MYFILE $line."\n";
}
print MYFILE "\n";
close MYFILE;


# Generate main.cpp
my @main = ();

push @main, "// $project_name Main";
push @main, "// Copyright 2013 Blamsoft, Inc.";

push @main, '#include <stdlib.h>';
push @main, '#include <math.h>';
push @main, '#include "Jukebox.h"';
push @main, '#include "debug.h"';
push @main, '#include "properties.h"';
push @main, '#include "outputs.h"';
push @main, '#include "dsp.h"';
if ($lcd) {
	push @main, '#include "lcd.h"';
}
push @main, '';

# tagIndex
push @main, 'enum tagIndex {';
push @main, '    // custom_properties';
push @main, '    instance,';

foreach my $cur_property (@property_keys) {
	if ($cur_property =~ /builtin_/) {
		next;
	}
	push @main, "    $cur_property,";
}

push @main, '    sizeofTags,';
push @main, '};';
push @main, '';

# CreateTagTable
push @main, 'static void CreateTagTable(int *tags) {';
push @main, '    // Custom Properties';
push @main, '    TJBox_ObjectRef customPropertiesRef = JBox_GetMotherboardObjectRef("/custom_properties");';
push @main, '    // Instance';
push @main, '    TJBox_PropertyRef propertyRef = JBox_MakePropertyRef(customPropertiesRef, "instance");';
push @main, '    TJBox_Tag propertyTag = JBox_GetPropertyTag(propertyRef);';
push @main, '    tags[instance] = (int)propertyTag;';

foreach my $cur_property (@property_keys) {
	if ($cur_property =~ /builtin_/) {
		next;
	}
	if ($properties{$cur_property}{ui_name}) {
		push @main, "    // $properties{$cur_property}{ui_name}";
	}
	push @main, "    propertyRef = JBox_MakePropertyRef(customPropertiesRef, \"$cur_property\");";
	push @main, "    propertyTag = JBox_GetPropertyTag(propertyRef);";
	push @main, "    tags[$cur_property] = (int)propertyTag;";
}

push @main, '}';
push @main, '';

# buffers struct
push @main, 'typedef struct buffers {';
push @main, '    // buffers';

foreach my $cur_audio_input (@audio_input_keys) {
	my $name = $cur_audio_input;
	push @main, "    TJBox_AudioSample *$name"."_samples;";
	push @main, "    TJBox_AudioSample *$name"."_samples_prev;";
}
foreach my $cur_audio_output (@audio_output_keys) {
	my $name = $cur_audio_output;
	push @main, "    TJBox_AudioSample *$name"."_samples;";
	push @main, "    TJBox_AudioSample *$name"."_samples_prev;";
}
foreach my $cur_audio_input (@audio_input_keys) {
	push @main, "    TJBox_Value $cur_audio_input"."_buffer;";
}
foreach my $cur_audio_output (@audio_output_keys) {
	push @main, "    TJBox_Value $cur_audio_output"."_buffer;";
}
foreach my $cur_audio_input (@audio_input_keys) {
	push @main, "    int $cur_audio_input"."_sample_count;";
}
foreach my $cur_audio_output (@audio_output_keys) {
	push @main, "    int $cur_audio_output"."_sample_count;";
}

push @main, '} buffers_t;';
push @main, '';

# instance struct
push @main, 'typedef struct instance {';
push @main,	'    int tags[sizeofTags];';
push @main,	'    data_t *data_cur;';
push @main,	'    data_t *data_prev;';
push @main,	'    outputs_t *outputs_cur;';
push @main,	'    outputs_t *outputs_prev;';
push @main,	'    buffers_t *buffers;';
push @main,	'    dsp_t *dsp_cur;';
push @main,	'    dsp_t *dsp_prev;';
if ($lcd) {
	push @main,	'    lcd_t *lcd;';
}
push @main,	'    bool crossfade;';
push @main,	"    $fp_type crossfade_counter;";
push @main,	"    $fp_type crossfade_increment;";
push @main,	'} instance_t;';
push @main, '';

# CreateNativeObject
push @main, 'void *JBox_Export_CreateNativeObject(const char iOperation[], const TJBox_Value iParams[], TJBox_UInt32 iParamCount) {';
push @main, '    if (iParams) {} // unused';
push @main, '    SetupDebug();';
push @main, '    WriteDebug("CreateNativeObject: %s\n", iOperation);';
push @main, '    instance_t *myInstance = NULL;';
push @main, "    if (*iOperation == 'I' && iParamCount == 0) {";
push @main, '        // instance';
push @main, '        myInstance = new instance_t;';
push @main, '        CreateTagTable(myInstance->tags);';
push @main, '        myInstance->data_cur = new data_t();';
push @main, '        myInstance->data_prev = new data_t();';
push @main, '        myInstance->outputs_cur = new outputs_t();';
push @main, '        myInstance->outputs_prev = new outputs_t();';
push @main, '        myInstance->buffers = new buffers_t;';
push @main, '        #if BLAM_MALLOC';
push @main, '        int alignment = JBox_GetMemoryAlignment();';
push @main, '        #endif';

foreach my $cur_audio_input (@audio_input_keys) {
	my $name = $cur_audio_input;
	push @main, "        myInstance->buffers->$name"."_samples = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);";
	push @main, "        memset(myInstance->buffers->$name\_samples, 0, BATCH_SIZE);";
	push @main, "        myInstance->buffers->$name"."_samples_prev = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);";
	push @main, "        memset(myInstance->buffers->$name\_samples_prev, 0, BATCH_SIZE);";
}

foreach my $cur_audio_output (@audio_output_keys) {
	my $name = $cur_audio_output;
	push @main, "        myInstance->buffers->$name"."_samples = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);";
	push @main, "        memset(myInstance->buffers->$name\_samples, 0, BATCH_SIZE);";
	push @main, "        myInstance->buffers->$name"."_samples_prev = (TJBox_AudioSample *)MALLOC(sizeof(TJBox_AudioSample)*BATCH_SIZE);";
	push @main, "        memset(myInstance->buffers->$name\_samples_prev, 0, BATCH_SIZE);";
}

push @main, '        myInstance->dsp_cur = new dsp_t(myInstance->data_cur, myInstance->outputs_cur);';
push @main, '        myInstance->dsp_prev = new dsp_t(myInstance->data_prev, myInstance->outputs_prev);';
if ($lcd) {
	push @main, '        myInstance->lcd = new lcd_t(myInstance->data);';
}
push @main, '        myInstance->crossfade = false;';
push @main, '        WriteDebug("Created instance! myInstance @ %x\n", myInstance);';
push @main, '    }';
push @main, '    else {';
push @main, '        WriteDebug("CreateNativeObject: iOperation = %s, iParamCount = %d\n", iOperation, iParamCount);';
push @main, '    }';
push @main, '    return myInstance;';
push @main, '}';
push @main, '';

# Constant Strings
push @main, 'const char *const bool_names[] = {';
push @main, '    "False",';
push @main, '    "True",';
push @main, '};';
push @main, '';

foreach my $cur_property (@property_keys) {
	if (@{$properties{$cur_property}{ui_selector}}) {
		my $name = $cur_property;
		$name =~ s/builtin_//;
		push @main, 'const char* const '.$name.'_names[] = {';
	}
	foreach my $selector_text (@{$properties{$cur_property}{ui_selector}}) {
		push @main, "    \"$selector_text\",";
	}
	if (@{$properties{$cur_property}{ui_selector}}) {
		push @main, '};';
		push @main, '';
	}
}

# RenderRealtime
push @main, 'void JBox_Export_RenderRealtime(void *iInstanceData, const TJBox_PropertyDiff iPropertyDiffs[], TJBox_UInt32 iDiffCount) {';
push @main, '    // receive the instance struct';
push @main, '    instance_t *myInstance = (instance_t*)iInstanceData;';
push @main, '    if (!myInstance) {';
push @main, '        WriteDebug("myInstance @ NULL\n");';
push @main, '        return;';
push @main, '    }';
push @main, '    data_t *curData = myInstance->data_cur;';
push @main, '    data_t *prevData = myInstance->data_prev;';
push @main, '    outputs_t *curOutputs = myInstance->outputs_cur;';
push @main, '    outputs_t *prevOutputs = myInstance->outputs_prev;';
if (@audio_input_keys or @audio_output_keys) {
	push @main, '    buffers_t *myBuffers = myInstance->buffers;';
}
push @main, '    dsp_t *curDSP = myInstance->dsp_cur;';
push @main, '    dsp_t *prevDSP = myInstance->dsp_prev;';
if ($lcd) {
	push @main, '    lcd_t *myLCD = myInstance->lcd;';
}
push @main, '    // process incoming property changes';
push @main, '    if (iDiffCount > 0) {';
push @main, '        for (int i = 0; i < (int)iDiffCount; i++) {';
push @main, '            // update note states';
push @main, '            if (iPropertyDiffs[i].fPropertyRef.fObject == JBox_GetMotherboardObjectRef("/note_states")) {';
if ($accepts_notes) {
	push @main, '                TJBox_Value value = iPropertyDiffs[i].fCurrentValue;';
	push @main, '                int velocity = (int)JBox_GetNumber(value);';
	push @main, '                curDSP->note(iPropertyDiffs[i].fAtFrameIndex, (int)iPropertyDiffs[i].fPropertyTag, velocity);';
	push @main, '                WriteDebug("Note %d, Velocity %d\n", (int)iPropertyDiffs[i].fPropertyTag, velocity);';	
}
push @main, '                continue;';  
push @main, '            }';
push @main, '            // update curData';
push @main, '            if (myInstance->tags[instance] == (int)iPropertyDiffs[i].fPropertyTag) {';
push @main, '                WriteDebug("Instance! myInstance @ %x\n", myInstance);';
push @main, '            }';
push @main, '            else if (kJBox_EnvironmentMasterTune == (int)iPropertyDiffs[i].fPropertyTag) {';
push @main, '                TJBox_Value master_tune = iPropertyDiffs[i].fCurrentValue;';
push @main, '                curData->master_tune = (int)JBox_GetNumber(master_tune);';
push @main, "                curData->master_tune_value = 440*($fp_type)pow(2, curData->master_tune/1200.0);";
push @main, '                WriteDebug("Master Tune Value: %f\n", curData->master_tune_value);';
push @main, '            }';
push @main, '            else if (kJBox_EnvironmentSystemSampleRate == (int)iPropertyDiffs[i].fPropertyTag) {';
push @main, '                TJBox_Value system_sample_rate = iPropertyDiffs[i].fCurrentValue;';
push @main, '                curData->system_sample_rate = (int)JBox_GetNumber(system_sample_rate);';
push @main, '                WriteDebug("System Sample Rate: %d\n", curData->system_sample_rate);';
push @main, '            }';
push @main, '            else if (kJBox_EnvironmentInstanceID == (int)iPropertyDiffs[i].fPropertyTag) {';
push @main, '                WriteDebug("Instance ID!\n");';
push @main, '            }';
push @main, '            else if (kJBox_TransportPlayPos == (int)iPropertyDiffs[i].fPropertyTag) {';
push @main, '                TJBox_Value value = iPropertyDiffs[i].fCurrentValue;';
push @main, "                $fp_type play_pos = ($fp_type)JBox_GetNumber(value);";
push @main, '                curDSP->transport(play_pos);';
push @main, '            }';
push @main, '            else if (kJBox_TransportTempo == (int)iPropertyDiffs[i].fPropertyTag) {';
push @main, '                TJBox_Value tempo = iPropertyDiffs[i].fCurrentValue;';
push @main, "                curData->tempo = ($fp_type)JBox_GetNumber(tempo);";
push @main, '                WriteDebug("Tempo: %f\n", curData->tempo);';
push @main, '            }';
push @main, '            else if (kJBox_TransportRequestResetAudio == (int)iPropertyDiffs[i].fPropertyTag) {';
push @main, '                curDSP->reset();';
push @main, '            }';

# Crossfade initialization
sub cross_fade {
	push @main, '                if (!myInstance->crossfade) {';
	push @main, '                    // Swap Data';
	push @main, '                    data_t *swapData = prevData;';
	push @main, '                    prevData = curData;';
	push @main, '                    curData = swapData;';
	push @main, '                    // Swap DSP';
	push @main, '                    dsp_t *swapDSP = prevDSP;';
	push @main, '                    prevDSP = curDSP;';
	push @main, '                    curDSP = swapDSP;';
	push @main, '                    // Initialize';
	push @main, '                    curData->copy(prevData);';
	push @main, '                    curDSP->init(prevDSP);';
	push @main, '                    // Start cross fade';
	push @main, '                    myInstance->crossfade = true;';
	push @main, '                    myInstance->crossfade_counter = 0.0;';
	push @main, "                    myInstance->crossfade_increment = ($fp_type)$_[0];";
	push @main, '                }';
}

# update curData when properties change

# Custom Properties
foreach my $cur_property (@property_keys) {
	if ($cur_property =~ /builtin_/) {
		next;
	}
	push @main, $space12."else if (myInstance->tags[$cur_property] == (int)iPropertyDiffs[i].fPropertyTag) {";
	if ($properties{$cur_property}{rt_owner}) {
		push @main, $space12."    // rt_owner property";
		push @main, $space12."}";
		next;
	}
	if ($properties{$cur_property}{crossfade}) {
		cross_fade($properties{$cur_property}{crossfade});
	}
	push @main, $space12."    TJBox_Value $cur_property = iPropertyDiffs[i].fCurrentValue;";
	my $ui_name = $properties{$cur_property}{ui_name};
	if (!$ui_name) {
		$ui_name = $cur_property;
		$ui_name =~ s/^(\w)/\U$1/;
	}
	if ($properties{$cur_property}{type} eq "boolean") {
		push @main, $space16."curData->$cur_property = JBox_GetBoolean($cur_property) != 0;";
		push @main, $space16."WriteDebug(\"$ui_name: %s\\n\", bool_names[curData->$cur_property]);";
	}
	elsif ($properties{$cur_property}{type} eq "number" or $properties{$cur_property}{type} =~ /performance/) { 
		push @main, $space16."curData->$cur_property = ($properties{$cur_property}{c_type})JBox_GetNumber($cur_property);";
		if (@{$properties{$cur_property}{ui_selector}}) {
			push @main, $space16."WriteDebug(\"$ui_name: %s\\n\", $cur_property\_names[curData->$cur_property]);";
		}
		elsif ($properties{$cur_property}{c_type} eq "int") {
			push @main, $space16."WriteDebug(\"$ui_name: %d\\n\", curData->$cur_property);";
		}
		elsif ($properties{$cur_property}{c_type} eq "$fp_type") {
			push @main, $space16."WriteDebug(\"$ui_name: %f\\n\", curData->$cur_property);";
		}
	}
	else {
		error("Error: Unhandled property type for $cur_property\n");
	}
	push @main, $space12.'}';
}

if (@audio_input_keys) {
	# Audio Input Buffer Properties
	push @main, $space12.'else if (kJBox_AudioInputBuffer == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    TJBox_ObjectRef objectRef;';
	push @main, $space12.'    TJBox_PropertyRef propertyRef;';
	foreach my $audio_input (@audio_input_keys) {				
		push @main, $space16."objectRef = JBox_GetMotherboardObjectRef(\"/audio_inputs/$audio_input\");";
		push @main, $space16.'propertyRef = JBox_MakePropertyRef(objectRef, "buffer");';
		push @main, $space16.'if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		push @main, $space16.'    TJBox_Value value = JBox_LoadMOMProperty(propertyRef);';
		push @main, $space16.'    TJBox_DSPBufferInfo info = JBox_GetDSPBufferInfo(value);';
		push @main, $space16."    WriteDebug(\"$audio_inputs{$audio_input}{ui_name} Buffer! %d samples\\n\", info.fSampleCount);";
		push @main, $space16."    myBuffers->$audio_input\_buffer = value;";
		push @main, $space16."    myBuffers->$audio_input\_sample_count = (int)info.fSampleCount;";
		push @main, $space16.'    continue;';
		push @main, $space16.'}';
	}
	push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
	push @main, $space12.'}';

	# Audio Input Connected	Properties
	push @main, $space12.'else if (kJBox_AudioInputConnected == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    TJBox_ObjectRef objectRef;';
	push @main, $space12.'    TJBox_PropertyRef propertyRef;';
	foreach my $audio_input (@audio_input_keys) {				
		push @main, $space16."objectRef = JBox_GetMotherboardObjectRef(\"/audio_inputs/$audio_input\");";
		push @main, $space16.'propertyRef = JBox_MakePropertyRef(objectRef, "connected");';
		push @main, $space16.'if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		push @main, $space16."    TJBox_Value $audio_input\_connected = iPropertyDiffs[i].fCurrentValue;";
		push @main, $space16."    curData->$audio_input\_connected = JBox_GetBoolean($audio_input\_connected) != 0;";
		push @main, $space16."    WriteDebug(\"$audio_inputs{$audio_input}{ui_name} Connected: %s\\n\", bool_names[curData->$audio_input\_connected]);";
		push @main, $space16.'    continue;';
		push @main, $space16.'}';
	}
	push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
	push @main, $space12.'}';
}

if (@audio_output_keys) {
	# Audio Output Buffer Properties
	push @main, $space12.'else if (kJBox_AudioOutputBuffer == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    TJBox_ObjectRef objectRef;';
	push @main, $space12.'    TJBox_PropertyRef propertyRef;';
	foreach my $audio_output (@audio_output_keys) {				
		push @main, $space16."objectRef = JBox_GetMotherboardObjectRef(\"/audio_outputs/$audio_output\");";
		push @main, $space16.'propertyRef = JBox_MakePropertyRef(objectRef, "buffer");';
		push @main, $space16.'if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		push @main, $space16.'    TJBox_Value value = JBox_LoadMOMProperty(propertyRef);';
		push @main, $space16.'    TJBox_DSPBufferInfo info = JBox_GetDSPBufferInfo(value);';
		push @main, $space16."    WriteDebug(\"$audio_outputs{$audio_output}{ui_name} Buffer! %d samples\\n\", info.fSampleCount);";
		push @main, $space16."    myBuffers->$audio_output\_buffer = value;";
		push @main, $space16."    myBuffers->$audio_output\_sample_count = (int)info.fSampleCount;";
		push @main, $space16.'    continue;';
		push @main, $space16.'}';
	}
	push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
	push @main, $space12.'}';

	# Audio Output Connected Properties
	push @main, $space12.'else if (kJBox_AudioOutputConnected == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    TJBox_ObjectRef objectRef;';
	push @main, $space12.'    TJBox_PropertyRef propertyRef;';
	foreach my $audio_output (@audio_output_keys) {				
		push @main, $space16."objectRef = JBox_GetMotherboardObjectRef(\"/audio_outputs/$audio_output\");";
		push @main, $space16.'propertyRef = JBox_MakePropertyRef(objectRef, "connected");';
		push @main, $space16.'if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		push @main, $space16."    TJBox_Value $audio_output\_connected = iPropertyDiffs[i].fCurrentValue;";
		push @main, $space16."    curData->$audio_output\_connected = JBox_GetBoolean($audio_output\_connected) != 0;";
		push @main, $space16."    WriteDebug(\"$audio_outputs{$audio_output}{ui_name} Connected: %s\\n\", bool_names[curData->$audio_output\_connected]);";
		push @main, $space16.'    continue;';
		push @main, $space16.'}';
	}
	push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
	push @main, $space12.'}';
	
	# Audio Output DSP Latency Properties
	push @main, $space12.'else if (kJBox_AudioOutputDSPLatency == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    TJBox_ObjectRef objectRef;';
	push @main, $space12.'    TJBox_PropertyRef propertyRef;';
	foreach my $audio_output (@audio_output_keys) {				
		push @main, $space16."objectRef = JBox_GetMotherboardObjectRef(\"/audio_outputs/$audio_output\");";
		push @main, $space16.'propertyRef = JBox_MakePropertyRef(objectRef, "dsp_latency");';
		push @main, $space16.'if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		push @main, $space16."    WriteDebug(\"$audio_outputs{$audio_output}{ui_name} DSP Latency!\\n\");";
		push @main, $space16.'    continue;';
		push @main, $space16.'}';
	}
	push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
	push @main, $space12.'}';
}

if (@cv_input_keys) {
	# CV Input Value Properties
	push @main, $space12.'else if (kJBox_CVInputValue == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    TJBox_ObjectRef objectRef;';
	push @main, $space12.'    TJBox_PropertyRef propertyRef;';
	foreach my $cv_input (@cv_input_keys) {				
		push @main, $space16."objectRef = JBox_GetMotherboardObjectRef(\"/cv_inputs/$cv_input\");";
		push @main, $space16.'propertyRef = JBox_MakePropertyRef(objectRef, "value");';
		push @main, $space16.'if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		push @main, $space16."    TJBox_Value $cv_input\_value = iPropertyDiffs[i].fCurrentValue;";
		push @main, $space16."    curData->$cv_input\_value = ($fp_type)JBox_GetNumber($cv_input\_value);";
		push @main, $space16."    if (curData->$cv_input\_value > 1.0) curData->$cv_input\_value = 1.0;";
		push @main, $space16."    if (curData->$cv_input\_value < -1.0) curData->$cv_input\_value = -1.0;";
		if (verbose) {
			push @main, $space16."    WriteDebug(\"$cv_inputs{$cv_input}{ui_name} Value: %f\\n\", curData->$cv_input\_value);";
		}
		push @main, $space16.'    continue;';
		push @main, $space16.'}';
	}
	push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
	push @main, $space12.'}';

	# CV Input Connected Properties
	push @main, $space12.'else if (kJBox_CVInputConnected == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    TJBox_ObjectRef objectRef;';
	push @main, $space12.'    TJBox_PropertyRef propertyRef;';
	foreach my $cv_input (@cv_input_keys) {				
		push @main, $space16."objectRef = JBox_GetMotherboardObjectRef(\"/cv_inputs/$cv_input\");";
		push @main, $space16.'propertyRef = JBox_MakePropertyRef(objectRef, "connected");';
		push @main, $space16.'if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		push @main, $space16."    TJBox_Value $cv_input\_connected = iPropertyDiffs[i].fCurrentValue;";
		push @main, $space16."    curData->$cv_input\_connected = JBox_GetBoolean($cv_input\_connected) != 0;";
		push @main, $space16."    WriteDebug(\"$cv_inputs{$cv_input}{ui_name} Connected: %s\\n\", bool_names[curData->$cv_input\_connected]);";
		push @main, $space16.'    continue;';
		push @main, $space16.'}';
	}
	push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
	push @main, $space12.'}';
}

if (@cv_output_keys) {
	# CV Output Value Properties
	push @main, $space12.'else if (kJBox_CVOutputValue == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    TJBox_ObjectRef objectRef;';
	push @main, $space12.'    TJBox_PropertyRef propertyRef;';
	foreach my $cv_output (@cv_output_keys) {				
		push @main, $space16."objectRef = JBox_GetMotherboardObjectRef(\"/cv_outputs/$cv_output\");";
		push @main, $space16.'propertyRef = JBox_MakePropertyRef(objectRef, "value");';
		push @main, $space16.'if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		push @main, $space16."    WriteDebug(\"$cv_outputs{$cv_output}{ui_name} Value!\\n\");";
		push @main, $space16.'    continue;';
		push @main, $space16.'}';
	}
	push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
	push @main, $space12.'}';

	# CV Output Connected Properties
	push @main, $space12.'else if (kJBox_CVOutputConnected == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    TJBox_ObjectRef objectRef;';
	push @main, $space12.'    TJBox_PropertyRef propertyRef;';
	foreach my $cv_output (@cv_output_keys) {				
		push @main, $space16."objectRef = JBox_GetMotherboardObjectRef(\"/cv_outputs/$cv_output\");";
		push @main, $space16.'propertyRef = JBox_MakePropertyRef(objectRef, "connected");';
		push @main, $space16.'if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		push @main, $space16."    TJBox_Value $cv_output\_connected = iPropertyDiffs[i].fCurrentValue;";
		push @main, $space16."    curData->$cv_output\_connected = JBox_GetBoolean($cv_output\_connected) != 0;";
		push @main, $space16."    WriteDebug(\"$cv_outputs{$cv_output}{ui_name} Connected: %s\\n\", bool_names[curData->$cv_output\_connected]);";
		push @main, $space16.'    continue;';
		push @main, $space16.'}';
	}
	push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
	push @main, $space12.'}';

	# CV Output DSP Latency Properties
	push @main, $space12.'else if (kJBox_CVOutputDSPLatency == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    TJBox_ObjectRef objectRef;';
	push @main, $space12.'    TJBox_PropertyRef propertyRef;';
	foreach my $cv_output (@cv_output_keys) {				
		push @main, $space16."objectRef = JBox_GetMotherboardObjectRef(\"/cv_outputs/$cv_output\");";
		push @main, $space16.'propertyRef = JBox_MakePropertyRef(objectRef, "dsp_latency");';
		push @main, $space16.'if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		push @main, $space16."    WriteDebug(\"$cv_outputs{$cv_output}{ui_name} DSP Latency!\\n\");";
		push @main, $space16.'    continue;';
		push @main, $space16.'}';
	}
	push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
	push @main, $space12.'}';
}

# Builtin Properties
=head
foreach my $cur_property (@property_keys) {
	if ($cur_property eq "builtin_onoffbypass") {
		push @main, $space12.'else if ((TJBox_Tag)-3 == iPropertyDiffs[i].fPropertyTag) { // || (TJBox_Tag)-1 == iPropertyDiffs[i].fPropertyTag) {';
		if ($properties{$cur_property}{crossfade}) {
			cross_fade($properties{$cur_property}{crossfade});
		}
		push @main, $space12.'    TJBox_Value onoffbypass = iPropertyDiffs[i].fCurrentValue;';
		push @main, $space12.'    curData->onoffbypass = (int)JBox_GetNumber(onoffbypass);';
		push @main, $space12.'    WriteDebug("On/Off/Bypass: %s\n", onoffbypass_names[curData->onoffbypass]);';
		push @main, $space12.'}';
	}
}
if ($display_function) {
	push @main, $space12.'else if (-1 == iPropertyDiffs[i].fPropertyTag) {';
	push @main, $space12.'    WriteDebug("Device Visible!\n");';
	push @main, $space12.'}';
}

# Unkown
push @main, $space12.'else {';
push @main, $space12.'    WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
push @main, $space12.'}';
=cut

push @main, $space12.'else {';
push @main, $space12.'    TJBox_ObjectRef customPropertiesRef = JBox_GetMotherboardObjectRef("/custom_properties");';
foreach my $cur_property (@property_keys) {
	if ($cur_property =~ /^builtin_/) {
		my $name = $cur_property;
		$name =~ s/^builtin_//;
		push @main, $space12."    TJBox_PropertyRef propertyRef = JBox_MakePropertyRef(customPropertiesRef, \"$cur_property\");";
        push @main, $space12.'    if (JBox_IsReferencingSameProperty(propertyRef, iPropertyDiffs[i].fPropertyRef)) {';
		if ($properties{$cur_property}{crossfade}) {
			cross_fade($properties{$cur_property}{crossfade}, 1);
		}
        push @main, $space12."        TJBox_Value $name = iPropertyDiffs[i].fCurrentValue;";
        push @main, $space12."        curData->$name = (int)JBox_GetNumber($name);";
		push @main, $space12."        WriteDebug(\"$name: %s\\n\", $name\_names[curData->$name]);";
		push @main, $space12.'    }';
	}
}
push @main, $space12.'    else {';
push @main, $space12.'        WriteDebug("Error: Tag %d, Key %s\n", iPropertyDiffs[i].fPropertyTag, iPropertyDiffs[i].fPropertyRef.fKey);';
push @main, $space12.'    }';
push @main, $space12.'}';


push @main, $space8.'}';
push @main, '    }';

# Update LCD
if ($lcd) {
	push @main, '    // Update LCD';
	push @main, '    myLCD->update();';
}

# Create DSP properties
%cv_applied = ();
foreach my $cv_input (@cv_input_keys) {
	foreach my $cur_property (@{$cv_inputs{$cv_input}{properties}}) {
		if ($cur_property) {
			if (!$cv_applied{$cur_property}) {
				my $c_type = $properties{$cur_property}{c_type};
				push @main, $space4."curData->$cur_property\_with_cv = curData->$cur_property;";
				$cv_applied{$cur_property} = true;
			}
		}
	}
} 

# Apply CV Inputs to Properties
push @main, $space4.'// Apply CV In';
foreach my $cv_input (@cv_input_keys) {
	foreach my $property (@{$cv_inputs{$cv_input}{properties}}) {
		my $name = "curData->$property\_with_cv";
		my $c_type = $properties{$property}{c_type}; 
		if ($c_type and $c_type eq "bool") {
			push @main, $space4."if (curData->$cv_input\_connected) {";
			push @main, $space4."    $name = curData->$cv_input\_value > 0.5;";
			push @main, $space4.'}';
		}
		elsif ($c_type and $c_type eq "$fp_type") {
			push @main, $space4."if (curData->$cv_input\_connected) {";
			push @main, $space4."    if (curData->$cv_input\_value > 0) {";
			push @main, $space4."        $name += curData->$cv_input\_value*(1 - $name);";
			push @main, $space4.'    }';
			push @main, $space4.'    else {';
			push @main, $space4."        $name += curData->$cv_input\_value*$name;";
			push @main, $space4.'    }';
			push @main, $space4.'}';
		}
		elsif ($c_type and $c_type eq "int") {
			my $min_define = "$property\_min";
			$min_define =~ s/(\w)/\U$1/g; 
			my $max_define = "$property\_max";
			$max_define =~ s/(\w)/\U$1/g; 
			push @main, $space4."if (curData->$cv_input\_connected) {";
			push @main, $space4."    if (curData->$cv_input\_value > 0) {";
			push @main, $space4."        $name += (int)(curData->$cv_input\_value*($max_define - $min_define - $name) + 0.5);";
			push @main, $space4.'    }';
			push @main, $space4.'    else {';
			push @main, $space4."        $name += (int)(curData->$cv_input\_value*$name + 0.5);";
			push @main, $space4.'    }';
			push @main, $space4.'}';
		}
		else {
			error("CV input $cv_input, property $property does not exist\n");
		}
	}
}

# Calculate values
push @main, '    // Unfiltered Values';
foreach my $cur_property (@property_keys) {
	if ($properties{$cur_property}{rt_owner}) {
		next;
	}
	my $formula;
	if ($properties{$cur_property}{data_to_gui}) {
		$formula = $properties{$cur_property}{data_to_gui};
	}
	elsif ($properties{$cur_property}{min} or $properties{$cur_property}{max}) {
		if ($properties{$cur_property}{c_type} eq "int") {
            my $name = "curData->$cur_property";
			if ($properties{$cur_property}{cv_property}) {
				$name = $name."_with_cv";
			}
            push @main, $space4."$name\_value = $name + $properties{$cur_property}{min};";
		}
		else {
			my $min = $properties{$cur_property}{min};
			my $max = $properties{$cur_property}{max};
			my $range = $max - $min;
			$formula = "$min + $range*data_value";
		} 
	}
	if ($formula) {
		$formula =~ s/math\.//;
		$formula =~ s/([0-9]+\.[0-9]+)/($fp_type)$1/g;	
		if (!$properties{$cur_property}{iir}) {
			my $name = "curData->$cur_property";
			if ($properties{$cur_property}{cv_property}) {
				$name = $name."_with_cv";
			}
			if ($cv_applied{$cur_property}) {
				my $name = "curData->$cur_property\_with_cv";		
			} 
			$formula =~ s/data_value/$name/g;
			if ($formula =~ /pow/) {
				push @main, $space4."if ($name != $name\_prev) {";	
				push @main, $space4."    $name\_value = ($fp_type)($formula);";
				push @main, $space4."    $name\_prev = $name;";
				push @main, $space4."}";
			}
			else {
				push @main, $space4."$name\_value = ($fp_type)($formula);";
			}
		}
	}
}

# Get Buffer Data
push @main, '    // Get Buffer Data';
foreach (my $i = 0; $i < @audio_input_keys; $i++) {
	my $name = $audio_input_keys[$i];
	if ($device_type eq "creative_fx" or $device_type eq "studio_fx") {
		push @main, "    if (curData->$audio_input_keys[$i]\_connected && (curData->onoffbypass != 0 || myInstance->crossfade_counter != curData->system_sample_rate)) {";		
	}
	else {
		push @main, "    if (curData->$audio_input_keys[$i]\_connected) {";
	}
	push @main, "        JBox_GetDSPBufferData(myBuffers->$audio_input_keys[$i]\_buffer, 0, myBuffers->$audio_input_keys[$i]\_sample_count, (TJBox_AudioSample *)myBuffers->$name\_samples);";
	push @main, "        if (myInstance->crossfade) {";
	push @main, "            JBox_GetDSPBufferData(myBuffers->$audio_input_keys[$i]\_buffer, 0, myBuffers->$audio_input_keys[$i]\_sample_count, (TJBox_AudioSample *)myBuffers->$name\_samples_prev);";
	push @main, '        }';
	push @main, '    }';	
}

# DSP Processing
push @main, '    // DSP Processing';
if ($device_type eq "helper") {
	push @main, "    curDSP->process();";	
}
else {
    if (@audio_input_keys) {
        push @main, '    TJBox_AudioSample *in_samples[] = {';
        foreach my $audio_input (@audio_input_keys) {
            my $name = $audio_input;
            push @main, "        myBuffers->$name\_samples,"
        }
        push @main, '    };';
    }
    if (@audio_output_keys) {
        push @main, '    TJBox_AudioSample *out_samples[] = {';
        foreach my $audio_output (@audio_output_keys) {
            my $name = $audio_output;
            push @main, "        myBuffers->$name\_samples,";
        }
        push @main, '    };';
    }
    my $arguments = "";
    if (@audio_input_keys) {
        $arguments .= 'in_samples, ';
    }
    if (@audio_output_keys) {
        $arguments .= 'out_samples, ';
    }
    $arguments .= 'BATCH_SIZE';
	push @main, "    curDSP->process($arguments);";
	push @main, '    if (myInstance->crossfade) {';
	push @main, '        // cross fade';
    if (@audio_input_keys) {
        push @main, '        TJBox_AudioSample *in_samples_prev[] = {';
        foreach my $audio_input (@audio_input_keys) {
            my $name = $audio_input;
            push @main, "            myBuffers->$name\_samples_prev,"
        }
        push @main, '        };';
    }
    if (@audio_output_keys) {
        push @main, '        TJBox_AudioSample *out_samples_prev[] = {';
        foreach my $audio_output (@audio_output_keys) {
            my $name = $audio_output;
            push @main, "            myBuffers->$name\_samples_prev,";
        }
        push @main, '        };';
    }
    $arguments = "";
    if (@audio_input_keys) {
        $arguments .= 'in_samples_prev, ';
    }
    if (@audio_output_keys) {
        $arguments .= 'out_samples_prev, ';
    }
    $arguments .= 'BATCH_SIZE';
	push @main, "        prevDSP->process($arguments);";
	push @main, '        for (int i = 0; i < BATCH_SIZE; i++) {';
	push @main, "            $fp_type cross_fader = ($fp_type)myInstance->crossfade_counter/curData->system_sample_rate;";
    foreach my $audio_output (@audio_output_keys) {
        my $name = $audio_output;
        push @main, "            myBuffers->$name\_samples[i] = (TJBox_AudioSample)(cross_fader*myBuffers->$name\_samples[i] + (1.0-cross_fader)*myBuffers->$name\_samples_prev[i]);";
    }
	push @main, '            if (myInstance->crossfade_counter < curData->system_sample_rate) {';
	push @main, '                myInstance->crossfade_counter += myInstance->crossfade_increment;';
	push @main, '            }';
	push @main, '        }';
	push @main, '        if (myInstance->crossfade_counter >= curData->system_sample_rate) {';
	push @main, '            myInstance->crossfade = false;';
	push @main, '        }';
	push @main, '    }';
    push @main, '    // Silence Detection';
    foreach my $audio_output (@audio_output_keys) {
        my $name = $audio_output;
        push @main, "    bool $audio_output\_silent = true;";
        push @main, "    for (int i = 0; i < myBuffers->$audio_output\_sample_count; i++) {";
        push @main, "        if (myBuffers->$name\_samples\[i] > kJBox_SilentThreshold || -myBuffers->$name\_samples\[i] > kJBox_SilentThreshold) {";
        push @main, "            $audio_output\_silent = false;";
        push @main, '            break;';
        push @main, '        }';
        push @main, '    }';
        push @main, "    if (!$audio_output\_silent) {";		
        push @main, "        JBox_SetDSPBufferData(myBuffers->$audio_output\_buffer, 0, myBuffers->$audio_output\_sample_count, (TJBox_AudioSample *)myBuffers->$name\_samples);";
        push @main, '    }';
    }
}

# Write Outputs
# Diff, Write, Swap
push @main, $space4.'bool outDiff = false;';
push @main, $space4.'// Write RT Owner';
foreach my $cur_property (@property_keys) {
	if (!$properties{$cur_property}{rt_owner}) {
		next;
	}
	push @main, $space4."if (curOutputs->$cur_property != prevOutputs->$cur_property) {";
	push @main, $space4."    TJBox_ObjectRef objectRef = JBox_GetMotherboardObjectRef(\"/custom_properties\");";
	if (verbose) {
		if ($properties{$cur_property}{c_type} eq "$fp_type") {
			push @main, $space8."WriteDebug(\"$properties{$cur_property}{ui_name}: %f\\n\", curOutputs->$cur_property);";
		}
		else {
			push @main, $space8."WriteDebug(\"$properties{$cur_property}{ui_name}: %d\\n\", curOutputs->$cur_property);";
		}
	}
	push @main, $space4."    JBox_StoreMOMPropertyAsNumber(objectRef, (TJBox_Tag)myInstance->tags[$cur_property], curOutputs->$cur_property);";
	push @main, $space4."    outDiff = true;";
	push @main, $space4.'}';
}
push @main, $space4.'// Write CV Output';
foreach my $cv_output (@cv_output_keys) {
	push @main, $space4."if (curData->$cv_output\_connected) {";
	push @main, $space4."    if (curOutputs->$cv_output != prevOutputs->$cv_output) {";
	push @main, $space4."        TJBox_ObjectRef objectRef = JBox_GetMotherboardObjectRef(\"/cv_outputs/$cv_output\");";
	if (verbose) {
		push @main, $space4."        WriteDebug(\"$cv_outputs{$cv_output}{ui_name}: %f\\n\", curOutputs->$cv_output);";
	}
	push @main, $space4."        JBox_StoreMOMPropertyAsNumber(objectRef, kJBox_CVOutputValue, curOutputs->$cv_output);";
	push @main, $space4."        outDiff = true;";
	push @main, $space4.'    }';
	push @main, $space4.'}';
}
push @main, $space4.'if (outDiff) {'; 
push @main, $space4.'    // Swap Outputs';
push @main, $space4.'    outputs_t *swapOutputs = prevOutputs;';
push @main, $space4.'    prevOutputs = curOutputs;';
push @main, $space4.'    curOutputs = swapOutputs;';
push @main, $space4.'    // Initialize';
push @main, $space4.'    curOutputs->copy(prevOutputs);';
push @main, $space4.'}';

# Store pointers
push @main, '    // Store Data pointers';
push @main, '    myInstance->data_cur = curData;';
push @main, '    myInstance->data_prev = prevData;';
push @main, '    myInstance->outputs_cur = curOutputs;';
push @main, '    myInstance->outputs_prev = prevOutputs;';
push @main, '    // Store DSP pointers';
push @main, '    myInstance->dsp_cur = curDSP;';
push @main, '    myInstance->dsp_prev = prevDSP;';

push @main, '}';
push @main, '';

# write main.cpp

abort_check();

open (MYFILE, ">$main_cpp");
foreach my $line (@main) {
	print MYFILE $line."\n";
}
print MYFILE "\n";
close MYFILE;

# Create realtime controller
my @rtc = ();

push @rtc, "-- $project_name Main";
push @rtc, '-- Copyright 2013 Blamsoft, Inc.';
push @rtc, 'format_version = "1.0"';
push @rtc, '';

push @rtc, 'rtc_bindings = {';
#	{ source = "/custom_properties/instance", dest = "/global_rtc/init_instance" },
push @rtc, '}';
push @rtc, '';

push @rtc, 'global_rtc = {';
#	-- Function to create a new instance of the 45 if the sample rate changes
#	init_instance = function (source_property_path, new_value)
#		if new_value == nil then
#			instance = jbox.make_native_object_rw("Instance", {})
#			jbox.store_property("/custom_properties/instance", instance);
#		end
#	end,
push @rtc, '}';
push @rtc, '';

push @rtc, 'sample_rate_setup = {';
push @rtc, '	native = {';
push @rtc, '		22050,';
push @rtc, '		44100,';
push @rtc, '		48000,';
push @rtc, '		88200,';
push @rtc, '		96000,';
push @rtc, '		192000';
push @rtc, '	}';
push @rtc, '}';
push @rtc, '';

push @rtc, 'rt_input_setup = {';
push @rtc, '	notify = {';
push @rtc, '		"/environment/*",';
if ($accepts_notes) {
	push @rtc, '		"/note_states/*",';
}
push @rtc, '		"/transport/play_pos",';
push @rtc, '		"/transport/tempo",';
push @rtc, '		"/transport/request_reset_audio",';
push @rtc, '		"/custom_properties/*",';
foreach my $audio_input (@audio_input_keys) {
	push @rtc, $space8."\"/audio_inputs/$audio_input/*\",";
}
foreach my $audio_output (@audio_output_keys) {
	push @rtc, $space8."\"/audio_outputs/$audio_output/*\",";
}
foreach my $cv_input (@cv_input_keys) {
	push @rtc, $space8."\"/cv_inputs/$cv_input/*\",";
}
foreach my $cv_output (@cv_output_keys) {
	push @rtc, $space8."\"/cv_outputs/$cv_output/*\",";
}
push @rtc, '	}';
push @rtc, '}';
push @rtc, '';

open (MYFILE, ">$realtime_controller_lua");
foreach my $line (@rtc) {
	print MYFILE $line."\n";
}
print MYFILE "\n";
close MYFILE;

# Create display.lua header
my @display_header = ();
my @display_body = ();
my $header_done = false;
if (-e $display_lua) {
	open (MYFILE, $display_lua);
	foreach my $line (<MYFILE>) {
		if ($line =~ /$display_function/ or $line =~ /user_code/) {
			$header_done = true;
		}
		if ($header_done) {
			push @display_body, $line;
		}
	}
	close MYFILE;

	open (MYFILE, ">$display_lua");
	
	push @display_header, "-- $project_name Display Script";
	push @display_header, "-- Copyright 2013 Blamsoft, Inc.";
	push @display_header, 'format_version = "1.0"';
	push @display_header, '';
	push @display_header, 'local terminal = {}';
	push @display_header, '';
	push @display_header, 'local function WriteDebug(str, param1, param2, param3)';
	push @display_header, '    terminal[#terminal+1] = string.format(str , param1, param2, param3)';
	push @display_header, 'end';
	push @display_header, '';
	push @display_header, 'local function DisplayDebug(display_properties)';
	push @display_header, '    local width = display_properties.width';
	push @display_header, '    local height = display_properties.height';
	push @display_header, '    local t = #terminal';
	push @display_header, '    local i = 1.0';
	push @display_header, '    while (i > 0) do';
	push @display_header, '        local j = 1.0';
	push @display_header, '        while (j > 0) do';
	push @display_header, '            if terminal[t] then';
	push @display_header, '                jbox_display.draw_text((i-0.2)*width, (j-0.2)*height, i*width, j*height, "left", terminal[t], "Small LCD font", 255, 255, 255)';
	push @display_header, '            end';
	push @display_header, '            j = j - 0.2';
	push @display_header, '            t = t - 1';
	push @display_header, '        end';
	push @display_header, '        i = i - 0.2';
	push @display_header, '    end';
	push @display_header, 'end';
	push @display_header, '';
	
	my $offset = 1;
	foreach my $property (@display_properties) {
		$property =~ /\/(\w+)$/;
		push @display_header, "local $1\_offset = $offset";
		$offset++;
	}
	push @display_header, '';
	
	my %used_formulas = ();
	
	foreach my $cur_property (@property_keys) {
		my $data_to_gui = $properties{$cur_property}{data_to_gui};
		my $min = $properties{$cur_property}{min};
		my $max = $properties{$cur_property}{max};
		if ($data_to_gui && !$used_formulas{$data_to_gui}) {
			push @display_header, "local function $cur_property\_gui_value(data_value)";
			push @display_header, "    return $data_to_gui";
			push @display_header, "end";
			push @display_header, "";
			$used_formulas{$data_to_gui} = true;
		}
		elsif ($min or $max) {
			my $formula = "$min + ".($max - $min)."*data_value";
			if (!$used_formulas{$formula}) {
				push @display_header, "local function $cur_property\_gui_value(data_value)";
				push @display_header, "    return $formula";
				push @display_header, "end";
				push @display_header, "";
				$used_formulas{$formula} = true;			
			}
		}
	}
	
	foreach my $line (@display_header) {
		print MYFILE "$line\n";
	}
	
	print MYFILE @display_body;
	close MYFILE;
}
elsif ($display_function) {
	print "Warning: display.lua not found\n";
}

# Scan dsp.cpp
sub scan_dsp {
	my @dsp_cpp = ();

    unless (-e $dsp_cpp) {
        print("Warning: dsp.cpp not found\n");
        return;
    }

	open (MYFILE, $dsp_cpp);
	while (<MYFILE>) {
		chomp;
		push @dsp_cpp, $_;
	}
	close MYFILE;

	my @dsp_h = ();

	open (MYFILE, $dsp_h);
	while (<MYFILE>) {
		chomp;
		push @dsp_h, $_;
	}
	close MYFILE;

	# Scan dsp.cpp for unfiltered properties

	my @filtered_properties = ();

	foreach my $cur_property (@property_keys) {
		unless ($properties{$cur_property}{iir}) {
			next;
		}
		push @filtered_properties, $cur_property;
	}

	my $line_num = 1;
	foreach my $line (@dsp_cpp) {
		foreach my $cur_property (@filtered_properties) {
			if ($line =~ /->($cur_property\w*)/) {
				my $longer_name = false;
				if ($1 ne $cur_property) {
					for my $property (@property_keys) {
						if ($property eq $1) {
							$longer_name = true;
						}
					}
				}
				unless ($1 =~ /filtered/ or $1 =~ /value/ or $longer_name) {
					$line =~ s/^\s*//;
					error("$cur_property used unfiltered at line $line_num: $line\n");
				}
			}
		}
		$line_num++;
	}
	
	my @cv_properties = ();

	foreach my $cur_property (@property_keys) {
		unless ($properties{$cur_property}{cv_property}) {
			next;
		}
		push @cv_properties, $cur_property;
	}

	$line_num = 1;
	foreach my $line (@dsp_cpp) {
		foreach my $cur_property (@cv_properties) {
			if ($line =~ /->($cur_property\w*)/) {
				my $longer_name = false;
				if ($1 ne $cur_property) {
					for my $property (@property_keys) {
						if ($property eq $1) {
							$longer_name = true;
						}
					}
				}
				unless ($1 =~ /with_cv/ or $longer_name) {
					$line =~ s/^\s*//;
					error("$cur_property used without cv at line $line_num: $line\n");
				}
			}
		}
		$line_num++;
	}
	
	
	# Scan for uninitialized variables

	my %class_variables = ();
	my $current_class = "";
	$scope = 0;
	my $in_parens = false;

	foreach my $line (@dsp_h) {
		unless ($in_parens) {
			if ($line =~ /class (\w+)/ and $scope eq 0) {
				$current_class = $1;
			}
			elsif ($line =~ /struct (\w+)/ and $scope eq 0) {
				$current_class = "struct";
			}
			elsif ($scope eq 1) { 
				if ($line =~ /(\w+) \*const (\w+);/) {
					$class_variables{$current_class}{$2} = $1;
				}
				elsif ($line =~ /(\w+) \*(\w+);/) {
					$class_variables{$current_class}{$2} = $1;
				}
				elsif ($line =~ /(\w+) (\w+);/) {
					unless ($line =~ /const/) {
						$class_variables{$current_class}{$2} = $1;
					}
				}
				elsif ($line =~ /^\s*(\w+) (\w+),/) {
					my $type = $1;
					my @vars = ($line =~ /(\w+),/g);
					push @vars, ($line =~ /(\w+);/);
					foreach my $var (@vars) {
						$class_variables{$current_class}{$var} = $type;
					}
				}
			}
		}
		my @characters = split(//, $line);
		foreach my $char (@characters) {
			if ($char eq "{") {
				$scope++;
			}
			elsif ($char eq "}") {
				$scope--;
			}
			if ($char eq "(") {
				$in_parens = true;
			}
			elsif ($char eq ")") {
				$in_parens = false;
			}
		}
	}

	my $constructor = false;
	$scope = 0;

	foreach my $line (@dsp_h) {
		if ($line =~ /class (\w+)/ and $scope eq 0) {
			$current_class = $1;
		}
		elsif (my @matches = ($line =~ /(\w+)\(/g) and $scope <= 1) {
			foreach (@matches) {
				if ($class_variables{$current_class}{$_}) {
					#print "Found: $_\n";
					delete $class_variables{$current_class}{$_};
				}
				elsif ($_ eq $current_class and $scope eq 1) {
					$constructor = true;
				}
				else {
					$constructor = false;
				}
			}
		}
		if (my @vars = ($line =~ /(\w+) =/g) and $constructor) {
			foreach my $var (@vars) {
				if ($class_variables{$current_class}{$var}) {
					delete $class_variables{$current_class}{$var};
				}
			}	
		}	
		my @characters = split(//, $line);
		foreach my $char (@characters) {
			if ($char eq "{") {
				$scope++;
			}
			elsif ($char eq "}") {
				$scope--;
			}  
		} 
	}

	foreach my $line (@dsp_cpp) {
		if ($line =~ /(\w+)::(\w+)/ and $scope eq 0) {
			if ($1 eq $2) {
				$current_class = $1;
				$constructor = true;
			}
			else {
				$constructor = false;
			}
		}
		if (my @matches = ($line =~ /(\w+)\(/g) and $scope eq 0) {
			foreach (@matches) {
				if ($class_variables{$current_class}{$_}) {
					#print "Found: $_\n";
					delete $class_variables{$current_class}{$_};
				}
			}
		}
		if (my @vars = ($line =~ /(\w+) =/g) and $constructor) {
			foreach my $var (@vars) {
				if ($class_variables{$current_class}{$var}) {
					delete $class_variables{$current_class}{$var};
				}
			}	
		}	
		my @characters = split(//, $line);
		foreach my $char (@characters) {
			if ($char eq "{") {
				$scope++;
			}
			elsif ($char eq "}") {
				$scope--;
			}  
		} 
	}

	my @classes = keys %class_variables;
	foreach my $class (@classes) {
		my @variables = keys $class_variables{$class};
		if ($class ne "struct") {
			foreach my $variable (@variables) {
				error("$variable in $class was not initialized\n");
			}
		}
	}
}
