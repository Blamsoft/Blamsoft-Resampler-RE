use strict;
use warnings;
use File::Find;
use constant true => 1;
use constant false => 0;

my @files;
my %names;
my %gone = ();

my $again = true;
while ($again) {
	$again = false;

	@files = ();
	%names = ();

	print("Collecting...\n");
	find(\&collect, ".");

	print("Processing...\n");
	foreach (@files) {
		#print "File: $_\n";
		open (MYFILE, $_);
		while (<MYFILE>) {
	 		chomp;
			foreach my $name (keys %names) {
				if (/\W$name/) {
		 			#print "$_\n";
					delete($names{$name});
				}
			}
		}
		close MYFILE;
	}

	foreach (sort keys %names) {
		if ($ARGV[0] and $ARGV[0] eq "-rm") {
			print "Deleting: $names{$_}\n";
			unlink($names{$_});
		}
		else {
			print "Unused: $names{$_}\n";
			$gone{$names{$_}} = true; 
		}
		$again = true;
	}
}
print "Done\n";

sub collect {
	if (-d or /\.lua/ or /\.png/ or /\.pl/) {
		return;
	}
	my $file = $File::Find::name;
	if ($gone{$file} or $file =~ /\/Intermediate\//) {
		return;
	}
	# Get names
	if (/(\w*\.dae)/ or /(\w*\.tga)/ or /(\w*\.sg)/) {
		$names{$1} = $file;
	}
	elsif (/materials_(\w*)\.library/) {
		$names{"propellerhead.$1"} = $file;
	}
	elsif (/(\w*\.device)/) {
	}
	else {
		print "Error! $_\n";
	}
	# Get files
	if (/\.dae/ or /\.tga/ or /\.lua/) {
		return;
	}
    push @files, $file;
}