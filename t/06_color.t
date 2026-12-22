use strict;
use open IO => 'utf8', ':std';
use Test::More 0.98;
use utf8;
use Data::Dumper;

use Text::ANSI::Fold qw(:constants);

my $fold = Text::ANSI::Fold->new;

sub color {
    my $code = { r => 31 , g => 32 , b => 34 }->{+shift};
    my @result;
    while (my($color, $plain) = splice @_, 0, 2) {
	push @result, "\e[${code}m" . $color . "\e[m";
	push @result, $plain if defined $plain;
    }
    join '', @result;
}

sub r { color 'r', @_ }
sub g { color 'g', @_ }
sub b { color 'b', @_ }

sub fold  { $fold->fold(@_) }
sub left  { (fold @_)[0] }
sub right { (fold @_)[1] }

{
    # Broken data
    is(left("\e",   width => 10), "\e",   "escape only");
    is(left("\e\e", width => 10), "\e\e", "two escapes");
    is(left("\e[",  width => 10), "\e[",  "escape [");
}

{
    $_ = r("12345678901234567890123456789012345678901234567890");
    is(left($_, width => 1), r("1"),             "ASCII: 1");
    is(left($_, width => 10), r("1234567890"),   "ASCII: 10");
    is(left($_, width => length), $_,         "ASCII: just");
    is(left($_, width => length($_) * 2), $_, "ASCII: long");
}

{
    $_ = r("一二三四五六七八九十");
    is(left($_, width => 1), r("一"),         "WIDECHAR: 1");
    is(left($_, width => 2), r("一"),         "WIDECHAR: 2");
    is(left($_, width => 3), r("一"),         "WIDECHAR: 3");
    is(left($_, width => 4), r("一二"),        "WIDECHAR: 4");
    is(left($_, width => 10), r("一二三四五"), "WIDECHAR: 10");
}

{
    $_ = r("一二三四五六七八九十" =~ /./g);
    is(left($_, width => 1), r("一"), "CYCLE: 1");
    is(left($_, width => 2), r("一"), "CYCLE: 2");
    is(left($_, width => 3), r("一"), "CYCLE: 3");
    is(left($_, width => 4), r(qw(一 二)), "CYCLE: 4");
    is(left($_, width => 6), r(qw(一 二 三)), "CYCLE: 6");
}

{
    $_ = r("一（二）三四五");

    is(left($_, width => 4), r("一（"), "linebreak_none: 4");
    is(left($_, width => 6), r("一（二"), "linebreak_none: 6");
    is(left($_, width => 8), r("一（二）"), "linebreak_none: 8");

    $fold->configure(linebreak => LINEBREAK_RUNIN);
    is(left($_, width => 2), r("一"), "linebreak_runin: 2");
    is(left($_, width => 4), r("一（"), "linebreak_runin: 4");
    is(left($_, width => 6), r("一（二）"), "linebreak_runin: 6");
    is(left($_, width => 8), r("一（二）"), "linebreak_runin: 8");

    $fold->configure(linebreak => LINEBREAK_ALL);
    is(left($_, width => 2), r("一"), "linebreak_runout: 2");
    is(left($_, width => 4), r("一"), "linebreak_runout: 4");
    is(left($_, width => 6), r("一（二）"), "linebreak_runout: 6");
    is(left($_, width => 8), r("一（二）"), "linebreak_runout: 8");
}

{
    $_ = r("一（二）三四五" =~ /./g);

    $fold->configure(linebreak => LINEBREAK_NONE);
    is(left($_, width => 4), r("一（" =~ /./g), "linebreak_none: 4");
    is(left($_, width => 6), r("一（二" =~ /./g), "linebreak_none: 6");
    is(left($_, width => 8), r("一（二）" =~ /./g), "linebreak_none: 8");

    $fold->configure(linebreak => LINEBREAK_RUNIN);
    is(left($_, width => 2), r("一" =~ /./g), "linebreak_runin: 2");
    is(left($_, width => 4), r("一（" =~ /./g), "linebreak_runin: 4");
    is(left($_, width => 6), r("一（二）" =~ /./g), "linebreak_runin: 6");
    is(left($_, width => 8), r("一（二）" =~ /./g), "linebreak_runin: 8");

    $fold->configure(linebreak => LINEBREAK_RUNOUT);
    is(left($_, width => 2), r("一" =~ /./g), "linebreak_runout: 2");
    is(left($_, width => 4), r("一" =~ /./g), "linebreak_runout: 4");
    is(left($_, width => 6), r("一（二" =~ /./g), "linebreak_runout: 6");
    is(left($_, width => 8), r("一（二）" =~ /./g), "linebreak_runout: 8");

    $fold->configure(linebreak => LINEBREAK_ALL);
    is(left($_, width => 2), r("一" =~ /./g), "linebreak_runall: 2");
    is(left($_, width => 4), r("一" =~ /./g), "linebreak_runall: 4");
    is(left($_, width => 6), r("一（二）" =~ /./g), "linebreak_runall: 6");
    is(left($_, width => 8), r("一（二）" =~ /./g), "linebreak_runall: 8");
}

{
    $_ = r("〇一（二）三四五" =~ /./g);

    $fold->configure(linebreak => LINEBREAK_NONE);
    is(left($_, width => 6),  r("〇一（" =~ /./g), "linebreak_none+: 6");
    is(left($_, width => 8),  r("〇一（二" =~ /./g), "linebreak_none+: 8");
    is(left($_, width => 10), r("〇一（二）" =~ /./g), "linebreak_none+: 10");

    $fold->configure(linebreak => LINEBREAK_RUNIN);
    is(left($_, width => 4),  r("〇一" =~ /./g), "linebreak_runin+: 4");
    is(left($_, width => 6),  r("〇一（" =~ /./g), "linebreak_runin+: 6");
    is(left($_, width => 8),  r("〇一（二）" =~ /./g), "linebreak_runin+: 8");
    is(left($_, width => 10), r("〇一（二）" =~ /./g), "linebreak_runin+: 10");

    $fold->configure(linebreak => LINEBREAK_RUNOUT);
    is(left($_, width => 4),  r("〇一" =~ /./g), "linebreak_runout+: 4");
    is(left($_, width => 6),  r("〇一" =~ /./g), "linebreak_runout+: 6");
    is(left($_, width => 8),  r("〇一（二" =~ /./g), "linebreak_runout+: 8");
    is(left($_, width => 10), r("〇一（二）" =~ /./g), "linebreak_runout+: 10");

    $fold->configure(linebreak => LINEBREAK_ALL);
    is(left($_, width => 4),  r("〇一" =~ /./g), "linebreak_runall+: 4");
    is(left($_, width => 6),  r("〇一" =~ /./g), "linebreak_runall+: 6");
    is(left($_, width => 8),  r("〇一（二）" =~ /./g), "linebreak_runall+: 8");
    is(left($_, width => 10), r("〇一（二）" =~ /./g), "linebreak_runall+: 10");
}

{
    $_ = r("赤").g("緑").b("青");
    is( left($_, width => 1), r("赤"),         "multicolor: 1");
    is(right($_, width => 3), g("緑").b("青"), "multicolor: 1 (right)");
    is( left($_, width => 2), r("赤"),         "multicolor: 2");
    is(right($_, width => 3), g("緑").b("青"), "multicolor: 2 (right)");
  {
    local $TODO = 'extra ANSI sequence';
    is( left($_, width => 3), r("赤"),         "multicolor: 3");
  }
    is( left($_, width => 3), r("赤").g(""),   "multicolor: 3 (current)");
    is(right($_, width => 3), g("緑").b("青"), "multicolor: 3 (right)");
    is( left($_, width => 4), r("赤").g("緑"), "multicolor: 4");
    is(right($_, width => 4), b("青"), "multicolor: 4");
}

{
    # SGR with subparameters, as in curly underline
    my $u = "\e[4:3m";
    is(left("${u}abcdefgh\e[m", width => 4), "${u}abcd\e[m", "colon: left");
    is(right("${u}abcdefgh\e[m", width => 4), "${u}efgh\e[m", "colon: color goes on");
    is(left("ab${u}cdefgh\e[m", width => 4), "ab${u}cd\e[m", "colon: in the middle");
    is(right("abcd${u}efgh\e[m", width => 4), "${u}efgh\e[m", "colon: at the fold");
    is(right("\e[4:3;31mabcdefgh\e[m", width => 4), "\e[4:3;31mefgh\e[m", "colon: with a semicolon");
    is(right("\e[38:2::255:0:0mabcdefgh\e[m", width => 4), "\e[38:2::255:0:0mefgh\e[m", "colon: 24bit color");
    is(left("ab\e[0:Kcdefgh", width => 4), "ab\e[0:Kcd\e[m", "colon: erase line");
}

{
    # The color ends just at the width, and its last word is carried to
    # the next line together with the text after it.
    my @opt = (width => 10, boundary => 'space');
    for my $reset ("\e[m", "\e[m\e[K") {
	(my $name = $reset) =~ s/\e/ESC/g;
	local $_ = "\e[31mcolor text${reset}. more";
	is( left($_, @opt), "\e[31mcolor \e[m",            "carried word: color is closed ($name)");
	is(right($_, @opt), "\e[31mtext${reset}. more",    "carried word: color goes on ($name)");
    }
    # the color covers the carried word only
    is(right("plain \e[31mtext\e[m. more", @opt), "\e[31mtext\e[m. more", "carried word: colored by itself");
    # same for the characters carried by run-out
    my @ro = (width => 6, linebreak => LINEBREAK_RUNOUT, runout => 4);
    is( left("\e[31m赤い「\e[m青い", @ro), "\e[31m赤い\e[m",        "run-out: color is closed");
    is(right("\e[31m赤い「\e[m青い", @ro), "\e[31m「\e[m青い",      "run-out: color goes on");
    is( left("赤い\e[31m「\e[m青い", @ro), "赤い",                  "run-out: colored by itself (left)");
    is(right("赤い\e[31m「\e[m青い", @ro), "\e[31m「\e[m青い",      "run-out: colored by itself (right)");
    is( left("\e[1m赤い\e[31m「\e[m青い", @ro), "\e[1m赤い\e[m",    "run-out: colors nested (left)");
    is(right("\e[1m赤い\e[31m「\e[m青い", @ro), "\e[1m\e[31m「\e[m青い", "run-out: colors nested (right)");
    is( left("赤い\e[31m「赤い\e[m", @ro), "赤い",                  "run-out: color not closed yet (left)");
    is(right("赤い\e[31m「赤い\e[m", @ro), "\e[31m「赤い\e[m",      "run-out: color not closed yet (right)");
    # the color ends before the carried word
    is( left("\e[31mcolor\e[m text. more", @opt), "\e[31mcolor\e[m ", "carried word: no color (left)");
    is(right("\e[31mcolor\e[m text. more", @opt), "text. more",        "carried word: no color (right)");
}

{
    # Only ASCII digits are the parameters of a sequence
    unlike("\e[３m", qr/\A$Text::ANSI::Fold::color_re\z/, "color_re: full-width digit");
    unlike("\e[３K", qr/\A$Text::ANSI::Fold::erase_re\z/, "erase_re: full-width digit");
    my @opt = (width => 4, linebreak => LINEBREAK_NONE);
    is( left("ab\e[３mcdefgh", @opt), "ab\e[",     "full-width digit is not a color (left)");
    is(right("ab\e[３mcdefgh", @opt), "３mcdefgh", "full-width digit is not a color (right)");
}

done_testing;
