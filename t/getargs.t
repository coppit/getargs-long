#!./perl

use Getargs::Long;
use Test::More tests => 31;

package BAR;

sub make { bless {}, shift }

package FOO;

@ISA = qw(BAR);

package main;

my $FOO = FOO->make;
my $BAR = BAR->make;

sub try {
	my ($x, $y, $z, $t) = getargs(@_, qw(x=i y=ARRAY z t=FOO));
	return ($x, $y, $z, $t);
}

sub tryw {
	my ($x, $y, $z, $t) = getargs(@_, [qw(x=i y=ARRAY z t=FOO)]);
	return ($x, $y, $z, $t);
}

my ($x, $y, $z, $t);

eval { try(-x => -2, -t => $FOO, -Other => 1, -y => [], -z => undef) };
like($@,qr/switch: -Other\b/);

eval { try(-x => -2, -t => $FOO, -Y => [], -z => undef) };
like($@,qr/\bargument 'y' missing\b/);

($x, $y, $z, $t) = try(-x => -2, -t => $FOO, -y => [qw(A C)], -z => undef);
is($x,-2);
is(ref $y eq 'ARRAY' && $y->[1] eq 'C',1);
ok(!defined $z);
is(ref $t,'FOO');

eval { tryw(-x => -2, -t => $FOO, -Other => 1, -y => [], -z => undef) };
like($@,qr/switch: -Other\b/);

eval { tryw(-x => -2, -t => $FOO, -Y => [], -z => undef) };
like($@,qr/switch: -Y\b/);

($x, $y, $z, $t) = tryw(-t => $FOO, -z => []);
ok(!defined $x);
ok(!defined $y);
is(ref $z,'ARRAY');
is(ref $t,ref $FOO);


# A class name is not an object of that class
sub tryc {
	my ($t) = cgetargs(@_, qw(t=FOO));
	return $t;
}

eval { try(-x => 1, -t => 'FOO', -y => [], -z => 1) };
like($@,qr/'t' must be of type FOO but is not a reference/);
eval { tryc(-t => 'FOO') };
like($@,qr/'t' must be of type FOO but is not a reference/);
eval { tryc(-t => $BAR) };
like($@,qr/'t' must be of type FOO but is BAR\b/);
is(ref tryc(-t => $FOO),'FOO');

# Integer and number types, checked by both the interpreted and the cached routines
sub nums { my @r = getargs(@_, [qw(i=i n=n)]); return "@r" }
sub cnums { my @r = cgetargs(@_, [qw(i=i n=n)]); return "@r" }

foreach my $f (\&nums, \&cnums) {
	is($f->(i => -3, n => '-20.4'), '-3 -20.4');
	eval { $f->(i => 'abc') };
	like($@,qr/'i' must be an integer \(type 'i'\) but is abc/);
	eval { $f->(i => 1.5) };
	like($@,qr/'i' must be an integer/);
	eval { $f->(n => '1x') };
	like($@,qr/'n' must be a number \(type 'n'\) but is 1x/);
	eval { $f->(n => []) };
	like($@,qr/'n' must be scalar/);
}

# Argument definitions
eval { my @a; xgetargs(@a, [] => 'i') };
like($@,qr/Argument name must be scalar, not ARRAY/);
eval { my @a; xgetargs(@a, 'x') };
like($@,qr/even amount of arguments in extended mode/);

# Errors are reported where the routine was called, not at its getargs() call
eval { try(-x => 1) }; my $line = __LINE__;
like($@,qr/missing at \S+ line $line\.$/);
eval { tryc(-t => 1) }; $line = __LINE__;
like($@,qr/must be of type FOO but is not a reference at \S+ line $line\.$/);
eval { tryc(-t => $FOO, -bogus => 1) }; $line = __LINE__;
like($@,qr/Unknown switch: -bogus at \S+ line $line\.$/);
