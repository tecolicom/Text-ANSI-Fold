use strict;
use warnings;
use Test::More 0.98;
use utf8;

use Text::ANSI::Fold qw(ansi_fold ansi_unfold :constants);

binmode Test::More->builder->$_, ':encoding(utf8)'
    for qw(output failure_output todo_output);

sub visible {
    my $s = shift;
    $s =~ s/([\e\r\n\t])/{ "\e" => '\e', "\r" => '\r', "\n" => '\n', "\t" => '\t' }->{$1}/ger;
}

sub test {
    my($title, @data) = @_;
    subtest $title => sub {
        while (my($in, $out) = splice @data, 0, 2) {
            is(visible(ansi_unfold($in)), visible($out), visible($in));
        }
    };
}

test 'wide characters',
    "日本\n語"           => "日本語",
    "日\n本\n語"         => "日本語",
    "文章\nPerl"         => "文章 Perl",
    "Perl\n文章"         => "Perl 文章",
    "word\nword"         => "word word",
    "2026\n年"           => "2026 年",
    "ｱｲｳ\nｴｵ"            => "ｱｲｳｴｵ",
    "漢字\nｱｲｳ"          => "漢字ｱｲｳ";

test 'wide punctuation',
    "文章。\nPerl"       => "文章。Perl",
    "「引用」\nPerl"     => "「引用」Perl",
    "文章で\n「引用」"   => "文章で「引用」",
    "Perl\n「引用」"     => "Perl「引用」",
    "Perl\n（注）"       => "Perl（注）",
    "ｱｲｳ｡\nPerl"         => "ｱｲｳ｡Perl",
    "word.\nword"        => "word. word";

test 'ellipsis',
    "そして\n…"          => "そして…",
    "…\nそして"          => "…そして",
    "そして‥\n続き"      => "そして‥続き",
    "word\n…"            => "word …",
    "…\nword"            => "… word";

test 'other symbols are treated as Western characters',
    "文字 →\n文字"       => "文字 → 文字",
    "文字\n→ 文字"       => "文字 → 文字",
    "文字 —\n文字"       => "文字 — 文字",
    "3 ×\n三"            => "3 × 三",
    "文字\n= 文字"       => "文字 = 文字",
    "文字＝\n文字"       => "文字＝文字";

test 'Hangul',
    "한글\n한글"         => "한글 한글",
    "한글\n漢字"         => "한글 漢字",
    "漢字\n한글"         => "漢字 한글",
    "한글\n「인용」"     => "한글 「인용」",
    "文章。\n한글"       => "文章。한글";

test 'indent is removed',
    "日本\n    語"       => "日本語",
    "日本\n\t語"         => "日本語",
    "文章。\n    Perl"   => "文章。Perl",
    "a\n        b"       => "a b",
    "    日本\n    語"   => "    日本語",
    "    a\n    b"       => "    a b";

test 'space at the end of a line is kept as a space',
    "文章 \n続き"        => "文章 続き",
    "文章。 \nPerl"      => "文章。 Perl",
    "文章  \n  続き"     => "文章 続き",
    "a  \n  b"           => "a b";

test 'ideographic space is a character',
    "文章。\n\x{3000}次" => "文章。\x{3000}次",
    "文\x{3000}\n章"     => "文\x{3000}章",
    "文\x{3000}\nPerl"   => "文\x{3000}Perl",
    "Perl\n\x{3000}文"   => "Perl\x{3000}文";

test 'line breaks without text on both sides are left',
    "文章\n"             => "文章\n",
    "文章。\n"           => "文章。\n",
    "文章。\n\e[m"       => "文章。\n\e[m",
    "\n文章"             => "\n文章",
    "\e[1m\n文章"        => "\e[1m\n文章",
    "a \n"               => "a \n",
    "日\n本\n\n語\na\n"  => "日本\n\n語 a\n",
    "日\n  \n本"         => "日\n  \n本",
    "\n"                 => "\n",
    ""                   => "";

test 'CRLF',
    "日\r\n本\r\n"       => "日本\r\n",
    "a\r\nb\r\n\r\nc"    => "a b\r\n\r\nc";

my($link, $end) = ("\e]8;;http://example.com/a b\e\\", "\e]8;;\e\\");
test 'sequences are kept',
    "\e[1m文章。\e[m\nPerl"           => "\e[1m文章。\e[mPerl",
    "\e[1m文\e[m\n\e[4m章\e[m"        => "\e[1m文\e[m\e[4m章\e[m",
    "\e[1ma\e[m\n\e[1mb\e[m"          => "\e[1ma\e[m \e[1mb\e[m",
    "\e[32m  日本\e[m\n\e[32m  語\e[m" => "\e[32m  日本\e[m\e[32m語\e[m",
    "\e[1m文 \e[m\n章"                => "\e[1m文\e[m 章",
    "\e[1ma\e[K\e[m\nb"               => "\e[1ma\e[K\e[m b",
    "${link}文${end}\n${link}章${end}" => "${link}文${end}${link}章${end}",
    "文\n  ${link}  章${end}"         => "文${link}章${end}";

test 'combining characters and variation selectors',
    "葛\x{E0100}\n城"    => "葛\x{E0100}城",
    "か\x{3099}\nき"     => "か\x{3099}き",
    "e\x{301}\nf"        => "e\x{301} f";

subtest 'interscript' => sub {
    my @data = (
        "文章\nPerl"       => "文章Perl",
        "Perl\n文章"       => "Perl文章",
        "2026\n年"         => "2026年",
        "文章\n(注)"       => "文章(注)",
        "文章\n  Perl"     => "文章Perl",
        "\e[1m文\e[m\nPerl" => "\e[1m文\e[mPerl",
        "文章 \nPerl"      => "文章 Perl",
        "word\nword"       => "word word",
        "한글\nword"       => "한글 word",
        "한글\n漢字"       => "한글 漢字",
        "日本\n語"         => "日本語",
    );
    while (my($in, $out) = splice @data, 0, 2) {
        is visible(ansi_unfold($in, interscript => '')), visible($out), visible($in);
    }
    is ansi_unfold("文章\nPerl\n文", interscript => "\x{2009}"), "文章\x{2009}Perl\x{2009}文", 'string';
    is ansi_unfold("文章\nPerl", interscript => undef), "文章 Perl", 'undef is the default';
    is(Text::ANSI::Fold->new->text("文章\nPerl")->unfold(interscript => '')->text, "文章Perl", 'method');
};

subtest 'interscript by configure' => sub {
    my $text = "文章\nPerl";
    my $fold = Text::ANSI::Fold->new(interscript => '');
    is $fold->text($text)->unfold->text, "文章Perl", 'new';
    is $fold->text($text)->unfold(interscript => '-')->text, "文章-Perl", 'parameter of unfold';
    is $fold->text($text)->unfold(interscript => undef)->text, "文章Perl", 'undef is that of the object';
    is $fold->configure(interscript => '+')->text($text)->unfold->text, "文章+Perl", 'configure of the object';
    is ansi_unfold($text), "文章 Perl", 'function is not affected';

    Text::ANSI::Fold->configure(interscript => '');
    is ansi_unfold($text), "文章Perl", 'configure of the class';
    is ansi_unfold($text, interscript => ' '), "文章 Perl", 'parameter of ansi_unfold';
    is(Text::ANSI::Fold->new->text($text)->unfold->text, "文章 Perl", 'new object is not affected');
    Text::ANSI::Fold->configure(interscript => ' ');
    is ansi_unfold($text), "文章 Perl", 'restored';
};

subtest 'newline' => sub {
    is ansi_unfold("文\r章\ra\rb\n", newline => qr/\r/), "文章 a b\n", 'CR';
    is ansi_unfold("文\r\r章\r\ra",  newline => qr/\r+/), "文章 a", 'CRs';
    is ansi_unfold("文\r\r章\r\ra",  newline => qr/(\r)+/), "文章 a", 'group';
    is ansi_unfold("\e[1m文\e[m\r\r  章\r\ra", newline => qr/(\r)+/), "\e[1m文\e[m章 a", 'group with sequences';
    is ansi_unfold("文\r章", newline => "\r"), "文章", 'string';
    ok !eval { ansi_unfold("a\nb", width => 10); 1 }, 'unknown option';
    like $@, qr/width.* at \Q${\__FILE__}\E/, 'message';
};

subtest 'list of lines' => sub {
    my @data = (
        [ "日本", "語" ]                 => "日本語",
        [ "日本\n", "語\n" ]             => "日本語\n",
        [ "日本\n", "語" ]               => "日本語",
        [ "日本", "語\n" ]               => "日本語\n",
        [ "文章\r\n", "Perl\r\n" ]       => "文章 Perl\r\n",
        [ "word", "word" ]               => "word word",
        [ "word ", "  word" ]            => "word word",
        [ "  文章。", "  Perl" ]         => "  文章。Perl",
        [ "a", "", "b", "c" ]            => "a\n\nb c",
        [ "a\n", "\n", "b\n", "c\n" ]    => "a\n\nb c\n",
        [ "日\n本", "語" ]               => "日本語",
        [ "\e[1m文\e[m", "\e[1m章\e[m" ] => "\e[1m文\e[m\e[1m章\e[m",
        [ "a" ]                          => "a",
        [ "" ]                           => "",
        [ ]                              => "",
    );
    while (my($in, $out) = splice @data, 0, 2) {
        is visible(ansi_unfold($in)), visible($out), join '|', map visible($_), @$in;
    }
    is ansi_unfold([ "文章", "Perl" ], interscript => ''), "文章Perl", 'interscript';
    is visible(ansi_unfold([ "文", "章\r", "a\rb\n" ], newline => qr/\r/)), '文章 a b\n', 'newline';
    my @line = ("日\n", "本");
    ansi_unfold(\@line);
    is_deeply \@line, [ "日\n", "本" ], 'argument is not changed';
};

subtest 'argument is not changed' => sub {
    my $text = "日\n本";
    $_ = "keep";
    ansi_unfold($text);
    is $text, "日\n本", 'text';
    is $_, "keep", '$_';
    is ansi_unfold(undef), undef, 'undef';
};

subtest 'method' => sub {
    my $fold = Text::ANSI::Fold->new(width => 8);
    is_deeply [ $fold->text("これは\n文章です\n")->unfold->chops ],
              [ "これは文", "章です\n" ], 'chops';
    is_deeply [ $fold->text("これは\r文章です")->unfold(newline => qr/\r/)->chops ],
              [ "これは文", "章です" ], 'newline';
    is $fold->text("a\nb")->unfold->text, "a b", 'text';
    is(Text::ANSI::Fold->new->unfold->text, '', 'no text');
};

subtest 'unfold what is folded' => sub {
    my %text = (
        ja => "日本語の文章です。Perl は「引用」を使う言語で、とても長い文章を折り返します。" x 4,
        en => "This is a long line of English text, which has words and spaces only. " x 3 . "end",
        ko => "라고 하기도 합니다만 다른 널리 알려진 펄에 대한 문서를 참고하세요. " x 3 . "끝",
    );
    for my $lang (sort keys %text) {
        my $text = $text{$lang};
        my $fold = Text::ANSI::Fold->new(
            boundary => 'space', linebreak => LINEBREAK_ALL, runin => 4, runout => 4);
        my @fail = grep {
            ansi_unfold(join "\n", $fold->text($text)->chops(width => $_)) ne $text;
        } 20 .. 80;
        is "@fail", "", "$lang: width 20 to 80";
    }
    # text without spaces between scripts, folded without dividing JPCERT/CC
    my $text = "JPCERT/CCは、Webサイトで2026年の「注意喚起」やCyberNewsFlashなどの情報を公開しています。" x 4;
    my $fold = Text::ANSI::Fold->new(
        boundary => 'space', linebreak => LINEBREAK_ALL, runin => 4, runout => 4);
    my @fail = grep {
        ansi_unfold(join("\n", $fold->text($text)->chops(width => $_)), interscript => '') ne $text;
    } 20 .. 80;
    is "@fail", "", "ja, interscript => '': width 20 to 80";
};

done_testing;
