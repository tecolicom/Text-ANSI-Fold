use v5.14;
use warnings;
use utf8;
use Test::More;
use Text::ANSI::Fold qw(ansi_fold :constants);
binmode Test::More->builder->$_, ':utf8' for qw(output failure_output todo_output);

sub chops {
    my($text, $width, @opt) = @_;
    [ Text::ANSI::Fold->new(tornwide => 'left', width => $width, text => $text, @opt)->chops ];
}

is_deeply([ ansi_fold("漢字漢字", 5, tornwide => 'left') ], [ "漢字漢", "字", 6 ], 'fold');
is_deeply([ ansi_fold("漢字漢字", 4, tornwide => 'left') ], [ "漢字", "漢字", 4 ], 'not over the border');
is_deeply([ ansi_fold("abc", 5, tornwide => 'left') ], [ "abc", "", 3 ], 'short');
is_deeply([ ansi_fold("abcd\e[31m漢字\e[m", 5, tornwide => 'left') ],
	  [ "abcd\e[31m漢\e[m", "\e[31m字\e[m", 6 ], 'after a color');
is_deeply([ ansi_fold("abcdか\x{3099}x", 5, tornwide => 'left') ],
	  [ "abcdか\x{3099}", "x", 6 ], 'with a combining character');
is_deeply([ ansi_fold("abcd漢。x", 5, tornwide => 'left', linebreak => LINEBREAK_ALL, runin => 2, runout => 2) ],
	  [ "abcd漢", "。x", 6 ], 'no run-in after it');
is_deeply([ ansi_fold("漢字漢字", 5, tornwide => 'left', padding => 1) ], [ "漢字漢", "字", 6 ], 'padding');
is_deeply([ ansi_fold("漢字漢字", 5, splitwide => 1, lefthalf => '<', righthalf => '>') ],
	  [ "漢字<", ">字", 5 ], 'splitwide => 1 as before');

is_deeply(chops("漢字）abc xyz  123", [ 5, 5, 5, -1 ]), [ "漢字）", "abc ", "xyz  ", "123" ], 'one');
is_deeply(chops("漢字 漢字）xyz 123", [ 5, 5, 5, -1 ]), [ "漢字 ", "漢字）", "xyz ", "123" ], 'the second');
is_deeply(chops("漢字）漢字 xyz", [ 5, 5, -1 ]), [ "漢字）", "漢字", " xyz" ], 'not over the second');
is_deeply(chops("abc漢x", [ 4, 0, 1, -1 ]), [ "abc漢", "", "", "x" ], 'zero width, and a column covered');
is_deeply(chops("漢字）", [ 5, 5, -1 ]), [ "漢字）" ], 'the end');
is_deeply(chops("漢字漢字漢字", 5), [ "漢字漢", "字漢", "字" ], 'a single width');
is_deeply(chops("漢a漢", 1), [ "漢", "", "a", "漢" ], 'width 1');
is_deeply(chops("漢\cH漢abcd", [ 1, 3, -1 ]), [ "漢\cH漢", "ab", "cd" ], 'width 1, overstruck');
is_deeply(chops("abc漢\nabcdef", 4), [ "abc漢\n", "abcd", "ef" ], 'not over a newline');
{
    my @runin = (linebreak => LINEBREAK_ALL, runin => 2, runout => 2);
    is_deeply(chops("abcd。xyzw", [ 4, 4, -1 ], @runin), [ "abcd。", "xyzw" ], 'run-in is not taken from the next');
    is_deeply(chops("abc漢xyzw", [ 4, 4, -1 ], @runin), [ "abc漢", "xyz", "w" ], 'a wide character is, with run-in');
}
{
    my $fold = Text::ANSI::Fold->new(tornwide => 'left', text => "漢字）abc xyz");
    $fold->chops(width => [ 5, 5, -1 ], length => \my @length);
    is_deeply(\@length, [ 6, 4, 3 ], 'length');
}

my @half = (lefthalf => '<', righthalf => '>');
for ([ [] => 'right' ], [ [ tornwide => 'right' ] => 'right' ], [ [ splitwide => 0 ] => 'right' ],
     [ [ tornwide => 'split' ] => 'split' ], [ [ splitwide => 1 ] => 'split' ],
     [ [ splitwide => 1, tornwide => undef ] => 'split' ],
     [ [ splitwide => 1, tornwide => 'right' ] => 'right' ], [ [ splitwide => 1, tornwide => 'left' ] => 'left' ]) {
    my($opt, $name) = @$_;
    my $expect = { right => [ "漢字", "漢字", 4 ], left => [ "漢字漢", "字", 6 ], split => [ "漢字<", ">字", 5 ] }->{$name};
    is_deeply([ ansi_fold("漢字漢字", 5, @half, @$opt) ], $expect, join(' ', map { $_ // 'undef' } @$opt) . " is $name");
}
# the width of 1
for ([ right => "漢", "ab", "字c" ], [ left => "漢", "a", "b字c" ], [ split => "<", ">a", "b字c" ]) {
    my($torn, @expect) = @$_;
    is_deeply([ Text::ANSI::Fold->new(tornwide => $torn, @half, text => "漢ab字c")->chops(width => [ 1, 2, -1 ]) ],
	      \@expect, "width 1, $torn");
}
for my $bad ('both', '', 1) {
    ok(!eval { ansi_fold("漢字", 3, tornwide => $bad); 1 }, "tornwide => '$bad' is an error");
    like($@, qr/invalid tornwide/, 'the message');
}

done_testing;
