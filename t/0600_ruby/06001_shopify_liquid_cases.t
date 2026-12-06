use strict;
use warnings;
use lib qw[../../lib ../../blib/lib];
use Test::More;
use JSON::PP;
use Template::Liquid;

# Template cases from Shopify's Liquid, the Ruby original, that this dist
# renders as Ruby does: each assert_template_result in its test suite whose
# arguments can be worked out without running Ruby (literals, and strings
# built from them by interpolation, + and * or a helper in the same file),
# taken from https://github.com/Shopify/liquid commit 15a2e32. A case that
# fails here is behaviour this dist used to share with Ruby Liquid.
#
# The cases are from Liquid, under its license:
#
# Copyright (c) 2005, 2006 Tobias Luetke
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to
# deal in the Software without restriction, including without limitation the
# rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
# sell copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in
# all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
# FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
# IN THE SOFTWARE.
my $cases = JSON::PP->new->utf8->decode(do { local $/; <DATA> });

# JSON's true and false, as Perl's own.
sub plain {
    my $v = shift;
    return $v ? !!1 : !!0                           if JSON::PP::is_bool($v);
    return [map { plain($_) } @$v]                  if ref $v eq 'ARRAY';
    return {map { $_ => plain($v->{$_}) } keys %$v} if ref $v eq 'HASH';
    return $v;
}
for my $case (@$cases) {
    local $SIG{__WARN__} = sub { };
    my $out = eval {
        Template::Liquid->parse($case->{template})
            ->render(%{plain($case->{assigns})});
    };
    is $out, $case->{expected}, "$case->{file} line $case->{line}"
        or diag "template: $case->{template}",
        defined $out ? () : "died: $@";
}
done_testing;
__DATA__
[
  {
    "file": "test/integration/assign_test.rb",
    "line": 13,
    "expected": "Print this-thing",
    "template": "{% assign this-thing = 'Print this-thing' -%}\n{{ this-thing -}}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/assign_test.rb",
    "line": 17,
    "expected": ".foo.",
    "template": "{% assign foo = values %}.{{ foo[0] }}.",
    "assigns": {
      "values": [
        "foo",
        "bar",
        "baz"
      ]
    }
  },
  {
    "file": "test/integration/assign_test.rb",
    "line": 23,
    "expected": ".bar.",
    "template": "{% assign foo = values %}.{{ foo[1] }}.",
    "assigns": {
      "values": [
        "foo",
        "bar",
        "baz"
      ]
    }
  },
  {
    "file": "test/integration/assign_test.rb",
    "line": 31,
    "expected": ".bar.",
    "template": "{% assign foo = values | split: \",\" %}.{{ foo[1] }}.",
    "assigns": {
      "values": "foo,bar,baz"
    }
  },
  {
    "file": "test/integration/blank_test.rb",
    "line": 43,
    "expected": "",
    "template": "{% for i in (1..10) %}{% unless true %} {% endunless %}{% endfor %}{% if true %}{% unless true %} {% endunless %}{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/blank_test.rb",
    "line": 47,
    "expected": "           ",
    "template": "{% for i in (1..10) %} {% if false %} this never happens, but still, this block is not blank {% endif %}{% endfor %}{% if true %} {% if false %} this never happens, but still, this block is not blank {% endif %}{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/blank_test.rb",
    "line": 78,
    "expected": "     x      x      x      x      x      x      x      x      x      x      x ",
    "template": "{% for i in (1..10) %}     x {% endfor %}{% if true %}     x {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/blank_test.rb",
    "line": 90,
    "expected": "                      ",
    "template": "{% for i in (1..10) %} {% raw %} {% endraw %}{% endfor %}{% if true %} {% raw %} {% endraw %}{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/blank_test.rb",
    "line": 114,
    "expected": "   x     x     x     x     x     x     x     x     x     x     x  ",
    "template": "{% for i in (1..10) %} {% assign foo = 'else' %} {% case foo %} {% when 'bar' %} {% when 'whatever' %} {% else %} x {% endcase %} {% endfor %}{% if true %} {% assign foo = 'else' %} {% case foo %} {% when 'bar' %} {% when 'whatever' %} {% else %} x {% endcase %} {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/capture_test.rb",
    "line": 9,
    "expected": "test string",
    "template": "{% capture var %}test string{% endcapture %}{{var}}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/capture_test.rb",
    "line": 21,
    "expected": "Print this-thing",
    "template": "{% capture this-thing %}Print this-thing{% endcapture -%}\n{{ this-thing -}}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/capture_test.rb",
    "line": 35,
    "expected": "test-string",
    "template": "{% assign var = '' -%}\n{% if true -%}\n  {% capture var %}first-block-string{% endcapture -%}\n{% endif -%}\n{% if true -%}\n  {% capture var %}test-string{% endcapture -%}\n{% endif -%}\n{{var-}}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/capture_test.rb",
    "line": 48,
    "expected": "3-3",
    "template": "{% assign first = '' -%}\n{% assign second = '' -%}\n{% for number in (1..3) -%}\n  {% capture first %}{{number}}{% endcapture -%}\n  {% assign second = first -%}\n{% endfor -%}\n{{ first }}-{{ second -}}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 142,
    "expected": "true",
    "template": "{% if numbers.size == 4 %}true{% endif %}",
    "assigns": {
      "numbers": [
        1,
        2,
        3,
        4
      ]
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 154,
    "expected": "true",
    "template": "{% if numbers.size == 1000 %}true{% endif %}",
    "assigns": {
      "numbers": {
        "1": 1,
        "2": 2,
        "3": 3,
        "4": 4,
        "size": 1000
      }
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 162,
    "expected": "godz",
    "template": "{{ oh-my }}",
    "assigns": {
      "oh-my": "godz"
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 215,
    "expected": "tobi",
    "template": "{{ hash.name }}",
    "assigns": {
      "hash": {
        "name": "tobi"
      }
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 220,
    "expected": "pass",
    "template": "{% if true == expect %}pass{% endif %}",
    "assigns": {
      "expect": true
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 221,
    "expected": "pass",
    "template": "{% if false == expect %}pass{% endif %}",
    "assigns": {
      "expect": false
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 225,
    "expected": "pass",
    "template": "{% if 100 == expect %}pass{% endif %}",
    "assigns": {
      "expect": 100
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 230,
    "expected": "hello!",
    "template": "{{ \"hello!\" }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 231,
    "expected": "hello!",
    "template": "{{ 'hello!' }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 244,
    "expected": "a",
    "template": "{{ test[0] }}",
    "assigns": {
      "test": [
        "a",
        "b"
      ]
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 245,
    "expected": "b",
    "template": "{{ test[1] }}",
    "assigns": {
      "test": [
        "a",
        "b"
      ]
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 251,
    "expected": "1",
    "template": "{{ test.test[0] }}",
    "assigns": {
      "test": {
        "test": [
          1,
          2,
          3,
          4,
          5
        ]
      }
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 267,
    "expected": "003366",
    "template": "{{ colors.Blue[0] }}",
    "assigns": {
      "colors": {
        "Blue": [
          "003366",
          "336699",
          "6699CC",
          "99CCFF"
        ],
        "Green": [
          "003300",
          "336633",
          "669966",
          "99CC99"
        ],
        "Yellow": [
          "CC9900",
          "FFCC00",
          "FFFF99",
          "FFFFCC"
        ],
        "Red": [
          "660000",
          "993333",
          "CC6666",
          "FF9999"
        ]
      }
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 268,
    "expected": "FF9999",
    "template": "{{ colors.Red[3] }}",
    "assigns": {
      "colors": {
        "Blue": [
          "003366",
          "336699",
          "6699CC",
          "99CCFF"
        ],
        "Green": [
          "003300",
          "336633",
          "669966",
          "99CC99"
        ],
        "Yellow": [
          "CC9900",
          "FFCC00",
          "FFFF99",
          "FFFFCC"
        ],
        "Red": [
          "660000",
          "993333",
          "CC6666",
          "FF9999"
        ]
      }
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 273,
    "expected": "1",
    "template": "{{ test.first }}",
    "assigns": {
      "test": [
        1,
        2,
        3,
        4,
        5
      ]
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 274,
    "expected": "pass",
    "template": "{% if test.last == 5 %}pass{% endif %}",
    "assigns": {
      "test": [
        1,
        2,
        3,
        4,
        5
      ]
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 277,
    "expected": "1",
    "template": "{{ test.test.first }}",
    "assigns": {
      "test": {
        "test": [
          1,
          2,
          3,
          4,
          5
        ]
      }
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 278,
    "expected": "5",
    "template": "{{ test.test.last }}",
    "assigns": {
      "test": {
        "test": [
          1,
          2,
          3,
          4,
          5
        ]
      }
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 281,
    "expected": "1",
    "template": "{{ test.first }}",
    "assigns": {
      "test": [
        1
      ]
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 282,
    "expected": "1",
    "template": "{{ test.last }}",
    "assigns": {
      "test": [
        1
      ]
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 299,
    "expected": "baz",
    "template": "{{ foo }}",
    "assigns": {
      "foo": "baz"
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 316,
    "expected": "1",
    "template": "{{ array.first }}",
    "assigns": {
      "array": [
        1,
        2,
        3,
        4,
        5
      ]
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 327,
    "expected": "draft151cm",
    "template": "{{ product.variants.first.title }}",
    "assigns": {
      "product": {
        "variants": [
          {
            "title": "draft151cm"
          },
          {
            "title": "element151cm"
          }
        ]
      }
    }
  },
  {
    "file": "test/integration/context_test.rb",
    "line": 328,
    "expected": "element151cm",
    "template": "{{ product.variants.last.title }}",
    "assigns": {
      "product": {
        "variants": [
          {
            "title": "draft151cm"
          },
          {
            "title": "element151cm"
          }
        ]
      }
    }
  },
  {
    "file": "test/integration/expression_test.rb",
    "line": 13,
    "expected": "single quoted",
    "template": "{{'single quoted'}}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/expression_test.rb",
    "line": 14,
    "expected": "double quoted",
    "template": "{{\"double quoted\"}}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/expression_test.rb",
    "line": 15,
    "expected": "spaced",
    "template": "{{ 'spaced' }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/expression_test.rb",
    "line": 16,
    "expected": "spaced2",
    "template": "{{ 'spaced2' }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/expression_test.rb",
    "line": 17,
    "expected": "emoji🔥",
    "template": "{{ 'emoji🔥' }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/expression_test.rb",
    "line": 21,
    "expected": "456",
    "template": "{{ 456 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/expression_test.rb",
    "line": 27,
    "expected": "-17.42",
    "template": "{{ -17.42 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/expression_test.rb",
    "line": 28,
    "expected": "2.5",
    "template": "{{ 2.5 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/filter_test.rb",
    "line": 62,
    "expected": "4",
    "template": "{{var | size}}",
    "assigns": {
      "var": "abcd"
    }
  },
  {
    "file": "test/integration/filter_test.rb",
    "line": 76,
    "expected": "3",
    "template": "{{value | sort}}",
    "assigns": {
      "value": 3
    }
  },
  {
    "file": "test/integration/filter_test.rb",
    "line": 126,
    "expected": "bla blub",
    "template": "{{ var | strip_html }}",
    "assigns": {
      "var": "<b>bla blub</a>"
    }
  },
  {
    "file": "test/integration/filter_test.rb",
    "line": 138,
    "expected": "Blub",
    "template": "{{ var | capitalize }}",
    "assigns": {
      "var": "blub"
    }
  },
  {
    "file": "test/integration/filter_test.rb",
    "line": 142,
    "expected": "1000",
    "template": "{{ var | xyzzy }}",
    "assigns": {
      "var": 1000
    }
  },
  {
    "file": "test/integration/output_test.rb",
    "line": 41,
    "expected": " bmw ",
    "template": " {{best_cars}} ",
    "assigns": {
      "best_cars": "bmw"
    }
  },
  {
    "file": "test/integration/parsing_quirks_test.rb",
    "line": 76,
    "expected": " YES ",
    "template": "{% if a == 'foo' or (b == 'bar' and c == 'baz') or false %} YES {% endif %}",
    "assigns": {
      "b": "bar",
      "c": "baz"
    }
  },
  {
    "file": "test/integration/parsing_quirks_test.rb",
    "line": 103,
    "expected": "here",
    "template": "{{ 'hi there' | split:\"t\"\" | reverse | first}}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/parsing_quirks_test.rb",
    "line": 104,
    "expected": "hi ",
    "template": "{{ 'hi there' | split:\"t\"\" | remove:\"i\" | first}}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/parsing_quirks_test.rb",
    "line": 110,
    "expected": "bar",
    "template": "{% assign 123foo = 'bar' %}{{ 123foo }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/parsing_quirks_test.rb",
    "line": 127,
    "expected": "result",
    "template": "{{ blank.x }}",
    "assigns": {
      "blank": {
        "x": "result"
      }
    }
  },
  {
    "file": "test/integration/self_drop_context_test.rb",
    "line": 91,
    "expected": "T",
    "template": "{% assign s = self %}{% if s == s %}T{% else %}F{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/self_drop_context_test.rb",
    "line": 99,
    "expected": "T",
    "template": "{% if self == self %}T{% else %}F{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 480,
    "expected": "abc",
    "template": "{{ ary | map:'foo' | map:'bar' }}",
    "assigns": {
      "ary": [
        {
          "foo": {
            "bar": "a"
          }
        },
        {
          "foo": {
            "bar": "b"
          }
        },
        {
          "foo": {
            "bar": "c"
          }
        }
      ]
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 571,
    "expected": "A B C",
    "template": "{{ array | map: 'value' | join: ' ' }}",
    "assigns": {
      "array": [
        {
          "handle": "alpha",
          "value": "A"
        },
        {
          "handle": "beta",
          "value": "B"
        },
        {
          "handle": "gamma",
          "value": "C"
        }
      ]
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 665,
    "expected": "f",
    "template": "{{ name | first }}",
    "assigns": {
      "name": "foo"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 666,
    "expected": "o",
    "template": "{{ name | last }}",
    "assigns": {
      "name": "foo"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 667,
    "expected": "",
    "template": "{{ name | first }}",
    "assigns": {
      "name": ""
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 668,
    "expected": "",
    "template": "{{ name | last }}",
    "assigns": {
      "name": ""
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 675,
    "expected": "2 2 2 2",
    "template": "{{ '1 1 1 1' | replace: '1', 2 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 680,
    "expected": "2 1 1 1",
    "template": "{{ '1 1 1 1' | replace_first: '1', 2 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 690,
    "expected": "   ",
    "template": "{{ '1 1 1 1' | remove: 1 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 693,
    "expected": " 1 1 1",
    "template": "{{ '1 1 1 1' | remove_first: 1 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 704,
    "expected": "ab c",
    "template": "{{ source | strip }}",
    "assigns": {
      "source": " ab c  "
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 705,
    "expected": "ab c",
    "template": "{{ source | strip }}",
    "assigns": {
      "source": " \tab c  \n \t"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 709,
    "expected": "ab c  ",
    "template": "{{ source | lstrip }}",
    "assigns": {
      "source": " ab c  "
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 710,
    "expected": "ab c  \n \t",
    "template": "{{ source | lstrip }}",
    "assigns": {
      "source": " \tab c  \n \t"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 714,
    "expected": " ab c",
    "template": "{{ source | rstrip }}",
    "assigns": {
      "source": " ab c  "
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 715,
    "expected": " \tab c",
    "template": "{{ source | rstrip }}",
    "assigns": {
      "source": " \tab c  \n \t"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 719,
    "expected": "abc",
    "template": "{{ source | strip_newlines }}",
    "assigns": {
      "source": "a\nb\nc"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 724,
    "expected": "a<br />\nb<br />\nc",
    "template": "{{ source | newline_to_br }}",
    "assigns": {
      "source": "a\nb\nc"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 729,
    "expected": "2",
    "template": "{{ 1 | plus:1 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 736,
    "expected": "4",
    "template": "{{ input | minus:operand }}",
    "assigns": {
      "input": 5,
      "operand": 1
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 737,
    "expected": "2.3",
    "template": "{{ '4.3' | minus:'2' }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 743,
    "expected": "17",
    "template": "{{ 17 | abs }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 744,
    "expected": "17",
    "template": "{{ -17 | abs }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 745,
    "expected": "17",
    "template": "{{ '17' | abs }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 746,
    "expected": "17",
    "template": "{{ '-17' | abs }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 747,
    "expected": "0",
    "template": "{{ 0 | abs }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 748,
    "expected": "0",
    "template": "{{ '0' | abs }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 749,
    "expected": "17.42",
    "template": "{{ 17.42 | abs }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 750,
    "expected": "17.42",
    "template": "{{ -17.42 | abs }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 751,
    "expected": "17.42",
    "template": "{{ '17.42' | abs }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 752,
    "expected": "17.42",
    "template": "{{ '-17.42' | abs }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 756,
    "expected": "12",
    "template": "{{ 3 | times:4 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 766,
    "expected": "4",
    "template": "{{ 12 | divided_by:3 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 767,
    "expected": "4",
    "template": "{{ 14 | divided_by:3 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 769,
    "expected": "5",
    "template": "{{ 15 | divided_by:3 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 772,
    "expected": "0.5",
    "template": "{{ 2.0 | divided_by:4 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 781,
    "expected": "1",
    "template": "{{ 3 | modulo:2 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 790,
    "expected": "5",
    "template": "{{ input | round }}",
    "assigns": {
      "input": 4.6
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 791,
    "expected": "4",
    "template": "{{ '4.3' | round }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 792,
    "expected": "4.56",
    "template": "{{ input | round: 2 }}",
    "assigns": {
      "input": 4.5612
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 802,
    "expected": "5",
    "template": "{{ input | ceil }}",
    "assigns": {
      "input": 4.6
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 803,
    "expected": "5",
    "template": "{{ '4.3' | ceil }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 812,
    "expected": "4",
    "template": "{{ input | floor }}",
    "assigns": {
      "input": 4.6
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 813,
    "expected": "4",
    "template": "{{ '4.3' | floor }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 822,
    "expected": "4",
    "template": "{{ 5 | at_most:4 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 823,
    "expected": "5",
    "template": "{{ 5 | at_most:5 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 824,
    "expected": "5",
    "template": "{{ 5 | at_most:6 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 826,
    "expected": "4.5",
    "template": "{{ 4.5 | at_most:5 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 833,
    "expected": "5",
    "template": "{{ 5 | at_least:4 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 834,
    "expected": "5",
    "template": "{{ 5 | at_least:5 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 835,
    "expected": "6",
    "template": "{{ 5 | at_least:6 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 837,
    "expected": "5",
    "template": "{{ 4.5 | at_least:5 }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 845,
    "expected": "bcd",
    "template": "{{ a | append: 'd'}}",
    "assigns": {
      "a": "bc",
      "b": "d"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 846,
    "expected": "bcd",
    "template": "{{ a | append: b}}",
    "assigns": {
      "a": "bc",
      "b": "d"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 861,
    "expected": "abc",
    "template": "{{ a | prepend: 'a'}}",
    "assigns": {
      "a": "bc",
      "b": "a"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 862,
    "expected": "abc",
    "template": "{{ a | prepend: b}}",
    "assigns": {
      "a": "bc",
      "b": "a"
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 872,
    "expected": "bar",
    "template": "{{ false | default: 'bar' }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 890,
    "expected": "a",
    "template": "{{ 'a' | to_number }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 894,
    "expected": "",
    "template": "{{ '' | date: '%D' }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 1079,
    "expected": "alpha delta",
    "template": "{{ array | where: 'ok' | map: 'handle' | join: ' ' }}",
    "assigns": {
      "array": [
        {
          "handle": "alpha",
          "ok": true
        },
        {
          "handle": "beta",
          "ok": false
        },
        {
          "handle": "gamma",
          "ok": false
        },
        {
          "handle": "delta",
          "ok": true
        }
      ]
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 1110,
    "expected": "alpha delta",
    "template": "{{ array | where: 'ok', true | map: 'handle' | join: ' ' }}",
    "assigns": {
      "array": [
        {
          "handle": "alpha",
          "ok": true
        },
        {
          "handle": "beta",
          "ok": false
        },
        {
          "handle": "gamma",
          "ok": false
        },
        {
          "handle": "delta",
          "ok": true
        }
      ]
    }
  },
  {
    "file": "test/integration/standard_filter_test.rb",
    "line": 1124,
    "expected": "beta gamma",
    "template": "{{ array | where: 'ok', false | map: 'handle' | join: ' ' }}",
    "assigns": {
      "array": [
        {
          "handle": "alpha",
          "ok": true
        },
        {
          "handle": "beta",
          "ok": false
        },
        {
          "handle": "gamma",
          "ok": false
        },
        {
          "handle": "delta",
          "ok": true
        }
      ]
    }
  },
  {
    "file": "test/integration/tags/continue_tag_test.rb",
    "line": 15,
    "expected": "",
    "template": "{% continue %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/cycle_tag_test.rb",
    "line": 13,
    "expected": "123",
    "template": "{%- for i in (1..3) -%}\n  {%- cycle '1', '2', '3' -%}\n{%- endfor -%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/cycle_tag_test.rb",
    "line": 26,
    "expected": "123",
    "template": "{%- assign a = 1 -%}\n{%- assign b = 2 -%}\n{%- assign c = 3 -%}\n{%- for i in (1..3) -%}\n  {% cycle a, b, c %}\n{%- endfor -%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/cycle_tag_test.rb",
    "line": 37,
    "expected": "112233",
    "template": "{%- for i in (1..3) -%}\n  {%- cycle 'placeholder1': 1, 2, 3 -%}\n  {%- cycle 'placeholder2': 1, 2, 3 -%}\n{%- endfor -%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/cycle_tag_test.rb",
    "line": 50,
    "expected": "112233",
    "template": "{%- assign placeholder1 = 'placeholder1' -%}\n{%- assign placeholder2 = 'placeholder2' -%}\n{%- for i in (1..3) -%}\n  {%- cycle placeholder1: 1, 2, 3 -%}\n  {%- cycle placeholder2: 1, 2, 3 -%}\n{%- endfor -%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/cycle_tag_test.rb",
    "line": 72,
    "expected": "121",
    "template": "{%- cycle \"1\", \"2\" -%}\n{%- cycle \"1\", \"2\" -%}\n{%- cycle \"1\", \"2\" -%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/cycle_tag_test.rb",
    "line": 83,
    "expected": "1211",
    "template": "{%- cycle \"1\", \"2\", -%}\n{%- cycle \"1\", \"2\", -%}\n{%- cycle \"1\", \"2\", -%}\n{%- cycle \"1\", -%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/cycle_tag_test.rb",
    "line": 101,
    "expected": "a",
    "template": "{% cycle .5: 'a', 'b' %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/cycle_tag_test.rb",
    "line": 123,
    "expected": "a",
    "template": "{% assign a = 'A' %}{% assign n = 'N' %}{% cycle       'a'  'b', 'c' %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/cycle_tag_test.rb",
    "line": 124,
    "expected": "a",
    "template": "{% assign a = 'A' %}{% assign n = 'N' %}{% cycle name: 'a'  'b', 'c' %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/cycle_tag_test.rb",
    "line": 125,
    "expected": "a",
    "template": "{% assign a = 'A' %}{% assign n = 'N' %}{% cycle name: 'a', 'b'  'c' %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 15,
    "expected": " yo  yo  yo  yo ",
    "template": "{%for item in array%} yo {%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3,
        4
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 16,
    "expected": "yoyo",
    "template": "{%for item in array%}yo{%endfor%}",
    "assigns": {
      "array": [
        1,
        2
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 17,
    "expected": " yo ",
    "template": "{%for item in array%} yo {%endfor%}",
    "assigns": {
      "array": [
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 18,
    "expected": "",
    "template": "{%for item in array%}{%endfor%}",
    "assigns": {
      "array": [
        1,
        2
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 33,
    "expected": "\n  yo\n\n  yo\n\n  yo\n\n",
    "template": "{%for item in array%}\n  yo\n{%endfor%}\n",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 38,
    "expected": "321",
    "template": "{%for item in array reversed %}{{item}}{%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 42,
    "expected": " 1  2  3 ",
    "template": "{%for item in (1..3) %} {{item}} {%endfor%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 52,
    "expected": " 1  2  3 ",
    "template": "{%for item in (1..foobar) %} {{item}} {%endfor%}",
    "assigns": {
      "foobar": 3
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 57,
    "expected": " 1  2  3 ",
    "template": "{%for item in (1..foobar.value) %} {{item}} {%endfor%}",
    "assigns": {
      "foobar": {
        "value": 3
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 66,
    "expected": " 1  2  3 ",
    "template": "{%for item in array%} {{item}} {%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 67,
    "expected": "123",
    "template": "{%for item in array%}{{item}}{%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 68,
    "expected": "123",
    "template": "{% for item in array %}{{item}}{% endfor %}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 69,
    "expected": "abcd",
    "template": "{%for item in array%}{{item}}{%endfor%}",
    "assigns": {
      "array": [
        "a",
        "b",
        "c",
        "d"
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 70,
    "expected": "a b c",
    "template": "{%for item in array%}{{item}}{%endfor%}",
    "assigns": {
      "array": [
        "a",
        " ",
        "b",
        " ",
        "c"
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 71,
    "expected": "abc",
    "template": "{%for item in array%}{{item}}{%endfor%}",
    "assigns": {
      "array": [
        "a",
        "",
        "b",
        "",
        "c"
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 76,
    "expected": " 1/3  2/3  3/3 ",
    "template": "{%for item in array%} {{forloop.index}}/{{forloop.length}} {%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 81,
    "expected": " 1  2  3 ",
    "template": "{%for item in array%} {{forloop.index}} {%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 82,
    "expected": " 0  1  2 ",
    "template": "{%for item in array%} {{forloop.index0}} {%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 83,
    "expected": " 2  1  0 ",
    "template": "{%for item in array%} {{forloop.rindex0}} {%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 84,
    "expected": " 3  2  1 ",
    "template": "{%for item in array%} {{forloop.rindex}} {%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 91,
    "expected": "+--",
    "template": "{%for item in array%}{% if forloop.first %}+{% else %}-{% endif %}{%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 99,
    "expected": "+++",
    "template": "{%for item in array%}+{%else%}-{%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 100,
    "expected": "-",
    "template": "{%for item in array%}+{%else%}-{%endfor%}",
    "assigns": {
      "array": [

      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 101,
    "expected": "-",
    "template": "{%for item in array%}+{%else%}-{%endfor%}",
    "assigns": {
      "array": null
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 106,
    "expected": "12",
    "template": "{%for i in array limit:2 %}{{ i }}{%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        0
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 107,
    "expected": "1234",
    "template": "{%for i in array limit:4 %}{{ i }}{%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        0
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 108,
    "expected": "3456",
    "template": "{%for i in array limit:4 offset:2 %}{{ i }}{%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        0
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 151,
    "expected": "123456",
    "template": "{%for item in array%}{%for i in item%}{{ i }}{%endfor%}{%endfor%}",
    "assigns": {
      "array": [
        [
          1,
          2
        ],
        [
          3,
          4
        ],
        [
          5,
          6
        ]
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 156,
    "expected": "890",
    "template": "{%for i in array offset:7 %}{{ i }}{%endfor%}",
    "assigns": {
      "array": [
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        0
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 236,
    "expected": "",
    "template": "{% for i in array.items %}{% break %}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 240,
    "expected": "1",
    "template": "{% for i in array.items %}{{ i }}{% break %}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 244,
    "expected": "",
    "template": "{% for i in array.items %}{% break %}{{ i }}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 248,
    "expected": "1234",
    "template": "{% for i in array.items %}{{ i }}{% if i > 3 %}{% break %}{% endif %}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 262,
    "expected": "3456",
    "template": "{% for item in array %}{% for i in item %}{% if i == 1 %}{% break %}{% endif %}{{ i }}{% endfor %}{% endfor %}",
    "assigns": {
      "array": [
        [
          1,
          2
        ],
        [
          3,
          4
        ],
        [
          5,
          6
        ]
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 268,
    "expected": "12345",
    "template": "{% for i in array.items %}{% if i == 9999 %}{% break %}{% endif %}{{ i }}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 289,
    "expected": "",
    "template": "{% for i in array.items %}{% continue %}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 293,
    "expected": "12345",
    "template": "{% for i in array.items %}{{ i }}{% continue %}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 297,
    "expected": "",
    "template": "{% for i in array.items %}{% continue %}{{ i }}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 301,
    "expected": "123",
    "template": "{% for i in array.items %}{% if i > 3 %}{% continue %}{% endif %}{{ i }}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 305,
    "expected": "1245",
    "template": "{% for i in array.items %}{% if i == 3 %}{% continue %}{% else %}{{ i }}{% endif %}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 318,
    "expected": "23456",
    "template": "{% for item in array %}{% for i in item %}{% if i == 1 %}{% continue %}{% endif %}{{ i }}{% endfor %}{% endfor %}",
    "assigns": {
      "array": [
        [
          1,
          2
        ],
        [
          3,
          4
        ],
        [
          5,
          6
        ]
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 324,
    "expected": "12345",
    "template": "{% for i in array.items %}{% if i == 9999 %}{% continue %}{% endif %}{{ i }}{% endfor %}",
    "assigns": {
      "array": {
        "items": [
          1,
          2,
          3,
          4,
          5
        ]
      }
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 332,
    "expected": "test string",
    "template": "{%for val in string%}{{val}}{%endfor%}",
    "assigns": {
      "string": "test string"
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 338,
    "expected": "test string",
    "template": "{%for val in string limit:1%}{{val}}{%endfor%}",
    "assigns": {
      "string": "test string"
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 371,
    "expected": ".1 .2 ",
    "template": "{% for inner in outer %}{{ forloop.parentloop.index }}.{{ forloop.index }} {% endfor %}",
    "assigns": {
      "outer": [
        [
          1,
          1,
          1
        ],
        [
          1,
          1,
          1
        ]
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 381,
    "expected": "oo",
    "template": "{% for a in (1..2) %}o{% for b in empty %}{% endfor %}{% endfor %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 398,
    "expected": "12345",
    "template": "{% for       item   in   items %}{{item}}{% endfor %}",
    "assigns": {
      "items": [
        1,
        2,
        3,
        4,
        5
      ]
    }
  },
  {
    "file": "test/integration/tags/for_tag_test.rb",
    "line": 456,
    "expected": "34",
    "template": "{% for item in items offset:2 limit:2 %}{{item}}{% endfor %}",
    "assigns": {
      "items": [
        1,
        2,
        3,
        4,
        5
      ]
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 9,
    "expected": "  ",
    "template": " {% if false %} this text should not go into the output {% endif %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 10,
    "expected": "  this text should go into the output  ",
    "template": " {% if true %} this text should go into the output {% endif %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 14,
    "expected": "  you rock ?",
    "template": "{% if false %} you suck {% endif %} {% if true %} you rock {% endif %}?",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 18,
    "expected": " NO ",
    "template": "{% assign v = false %}{% if v %} YES {% else %} NO {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 23,
    "expected": " YES ",
    "template": "{% if false %} NO {% else %} YES {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 24,
    "expected": " YES ",
    "template": "{% if true %} YES {% else %} NO {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 25,
    "expected": " YES ",
    "template": "{% if \"foo\" %} YES {% else %} NO {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 29,
    "expected": " YES ",
    "template": "{% if var %} YES {% endif %}",
    "assigns": {
      "var": true
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 33,
    "expected": " YES ",
    "template": "{% if a or b %} YES {% endif %}",
    "assigns": {
      "a": true,
      "b": true
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 34,
    "expected": " YES ",
    "template": "{% if a or b %} YES {% endif %}",
    "assigns": {
      "a": true,
      "b": false
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 35,
    "expected": " YES ",
    "template": "{% if a or b %} YES {% endif %}",
    "assigns": {
      "a": false,
      "b": true
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 36,
    "expected": "",
    "template": "{% if a or b %} YES {% endif %}",
    "assigns": {
      "a": false,
      "b": false
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 38,
    "expected": " YES ",
    "template": "{% if a or b or c %} YES {% endif %}",
    "assigns": {
      "a": false,
      "b": false,
      "c": true
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 39,
    "expected": "",
    "template": "{% if a or b or c %} YES {% endif %}",
    "assigns": {
      "a": false,
      "b": false,
      "c": false
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 43,
    "expected": " YES ",
    "template": "{% if a == true or b == true %} YES {% endif %}",
    "assigns": {
      "a": true,
      "b": true
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 44,
    "expected": " YES ",
    "template": "{% if a == true or b == false %} YES {% endif %}",
    "assigns": {
      "a": true,
      "b": true
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 45,
    "expected": "",
    "template": "{% if a == false or b == false %} YES {% endif %}",
    "assigns": {
      "a": true,
      "b": true
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 56,
    "expected": "YES",
    "template": "{% if android.name == 'Roy' %}YES{% endif %}",
    "assigns": {
      "order": {
        "items_count": 0
      },
      "android": {
        "name": "Roy"
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 61,
    "expected": "YES",
    "template": "{% if order.items_count == 0 %}YES{% endif %}",
    "assigns": {
      "order": {
        "items_count": 0
      },
      "android": {
        "name": "Roy"
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 69,
    "expected": " YES ",
    "template": "{% if true and true %} YES {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 70,
    "expected": "",
    "template": "{% if false and true %} YES {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 71,
    "expected": "",
    "template": "{% if true and false %} YES {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 75,
    "expected": "",
    "template": "{% if foo.bar %} NO {% endif %}",
    "assigns": {
      "foo": {
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 79,
    "expected": "",
    "template": "{% if var %} NO {% endif %}",
    "assigns": {
      "var": false
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 80,
    "expected": "",
    "template": "{% if var %} NO {% endif %}",
    "assigns": {
      "var": null
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 81,
    "expected": "",
    "template": "{% if foo.bar %} NO {% endif %}",
    "assigns": {
      "foo": {
        "bar": false
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 82,
    "expected": "",
    "template": "{% if foo.bar %} NO {% endif %}",
    "assigns": {
      "foo": {
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 83,
    "expected": "",
    "template": "{% if foo.bar %} NO {% endif %}",
    "assigns": {
      "foo": null
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 84,
    "expected": "",
    "template": "{% if foo.bar %} NO {% endif %}",
    "assigns": {
      "foo": true
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 86,
    "expected": " YES ",
    "template": "{% if var %} YES {% endif %}",
    "assigns": {
      "var": "text"
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 87,
    "expected": " YES ",
    "template": "{% if var %} YES {% endif %}",
    "assigns": {
      "var": true
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 88,
    "expected": " YES ",
    "template": "{% if var %} YES {% endif %}",
    "assigns": {
      "var": 1
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 89,
    "expected": " YES ",
    "template": "{% if var %} YES {% endif %}",
    "assigns": {
      "var": {
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 90,
    "expected": " YES ",
    "template": "{% if var %} YES {% endif %}",
    "assigns": {
      "var": [

      ]
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 91,
    "expected": " YES ",
    "template": "{% if \"foo\" %} YES {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 92,
    "expected": " YES ",
    "template": "{% if foo.bar %} YES {% endif %}",
    "assigns": {
      "foo": {
        "bar": true
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 93,
    "expected": " YES ",
    "template": "{% if foo.bar %} YES {% endif %}",
    "assigns": {
      "foo": {
        "bar": "text"
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 94,
    "expected": " YES ",
    "template": "{% if foo.bar %} YES {% endif %}",
    "assigns": {
      "foo": {
        "bar": 1
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 95,
    "expected": " YES ",
    "template": "{% if foo.bar %} YES {% endif %}",
    "assigns": {
      "foo": {
        "bar": {
        }
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 96,
    "expected": " YES ",
    "template": "{% if foo.bar %} YES {% endif %}",
    "assigns": {
      "foo": {
        "bar": [

        ]
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 98,
    "expected": " YES ",
    "template": "{% if var %} NO {% else %} YES {% endif %}",
    "assigns": {
      "var": false
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 99,
    "expected": " YES ",
    "template": "{% if var %} NO {% else %} YES {% endif %}",
    "assigns": {
      "var": null
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 100,
    "expected": " YES ",
    "template": "{% if var %} YES {% else %} NO {% endif %}",
    "assigns": {
      "var": true
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 101,
    "expected": " YES ",
    "template": "{% if \"foo\" %} YES {% else %} NO {% endif %}",
    "assigns": {
      "var": "text"
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 103,
    "expected": " YES ",
    "template": "{% if foo.bar %} NO {% else %} YES {% endif %}",
    "assigns": {
      "foo": {
        "bar": false
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 104,
    "expected": " YES ",
    "template": "{% if foo.bar %} YES {% else %} NO {% endif %}",
    "assigns": {
      "foo": {
        "bar": true
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 105,
    "expected": " YES ",
    "template": "{% if foo.bar %} YES {% else %} NO {% endif %}",
    "assigns": {
      "foo": {
        "bar": "text"
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 106,
    "expected": " YES ",
    "template": "{% if foo.bar %} NO {% else %} YES {% endif %}",
    "assigns": {
      "foo": {
        "notbar": true
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 107,
    "expected": " YES ",
    "template": "{% if foo.bar %} NO {% else %} YES {% endif %}",
    "assigns": {
      "foo": {
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 108,
    "expected": " YES ",
    "template": "{% if foo.bar %} NO {% else %} YES {% endif %}",
    "assigns": {
      "notfoo": {
        "bar": true
      }
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 112,
    "expected": "",
    "template": "{% if false %}{% if false %} NO {% endif %}{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 113,
    "expected": "",
    "template": "{% if false %}{% if true %} NO {% endif %}{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 114,
    "expected": "",
    "template": "{% if true %}{% if false %} NO {% endif %}{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 115,
    "expected": " YES ",
    "template": "{% if true %}{% if true %} YES {% endif %}{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 117,
    "expected": " YES ",
    "template": "{% if true %}{% if true %} YES {% else %} NO {% endif %}{% else %} NO {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 118,
    "expected": " YES ",
    "template": "{% if true %}{% if false %} NO {% else %} YES {% endif %}{% else %} NO {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 119,
    "expected": " YES ",
    "template": "{% if false %}{% if true %} NO {% else %} NONO {% endif %}{% else %} YES {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 123,
    "expected": "",
    "template": "{% if null < 10 %} NO {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 124,
    "expected": "",
    "template": "{% if null <= 10 %} NO {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 130,
    "expected": "",
    "template": "{% if 10 >= null %} NO {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 131,
    "expected": "",
    "template": "{% if 10 > null %} NO {% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 135,
    "expected": "0",
    "template": "{% if 0 == 0 %}0{% elsif 1 == 1%}1{% else %}2{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 136,
    "expected": "1",
    "template": "{% if 0 != 0 %}0{% elsif 1 == 1%}1{% else %}2{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 137,
    "expected": "2",
    "template": "{% if 0 != 0 %}0{% elsif 1 != 1%}1{% else %}2{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 139,
    "expected": "elsif",
    "template": "{% if false %}if{% elsif true %}elsif{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 143,
    "expected": "",
    "template": "{% if jerry == 1 %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 154,
    "expected": "yes",
    "template": "{% if 'bob' contains 'o' %}yes{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/if_else_tag_test.rb",
    "line": 155,
    "expected": "no",
    "template": "{% if 'bob' contains 'f' %}yes{% else %}no{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/include_tag_test.rb",
    "line": 375,
    "expected": "1",
    "template": "{% for i in (1..3) %}{{ i }}{% break %}{{ i }}{% endfor %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/increment_tag_test.rb",
    "line": 11,
    "expected": "0 0 1 2 1",
    "template": "{%increment port %} {%increment starboard%} {%increment port %} {%increment port%} {%increment starboard %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/inline_comment_test.rb",
    "line": 9,
    "expected": "",
    "template": "{%- # this is an inline comment -%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/inline_comment_test.rb",
    "line": 10,
    "expected": "",
    "template": "{%-# this is an inline comment -%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/inline_comment_test.rb",
    "line": 11,
    "expected": "",
    "template": "{% # this is an inline comment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/inline_comment_test.rb",
    "line": 12,
    "expected": "",
    "template": "{%# this is an inline comment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/inline_comment_test.rb",
    "line": 16,
    "expected": "",
    "template": "{%#this is an inline comment%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/inline_comment_test.rb",
    "line": 36,
    "expected": "",
    "template": "{%-\n  # That kind of block comment is also allowed.\n  # It would only be a stylistic difference.\n\n  # Much like JavaScript's /* */ comments and their\n  # leading * on new lines.\n-%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/inline_comment_test.rb",
    "line": 48,
    "expected": "",
    "template": "{%- liquid\n  ######################################\n  # We support comments like this too. #\n  ######################################\n-%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/inline_comment_test.rb",
    "line": 67,
    "expected": " -%}",
    "template": "{%- # {% echo 'hello world' %} -%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/liquid_tag_test.rb",
    "line": 112,
    "expected": "{% liquid echo 'test' %}\n",
    "template": "{% raw %}{% liquid echo 'test' %}{% endraw %}\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/raw_tag_test.rb",
    "line": 9,
    "expected": "{% comment %} test {% endcomment %}",
    "template": "{% raw %}{% comment %} test {% endcomment %}{% endraw %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/raw_tag_test.rb",
    "line": 16,
    "expected": ">{{ test }}<",
    "template": "> {%- raw -%}{{ test }}{%- endraw -%} <",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/raw_tag_test.rb",
    "line": 23,
    "expected": " Foobar {% invalid ",
    "template": "{% raw %} Foobar {% invalid {% endraw %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/raw_tag_test.rb",
    "line": 24,
    "expected": " Foobar invalid %} ",
    "template": "{% raw %} Foobar invalid %} {% endraw %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/raw_tag_test.rb",
    "line": 25,
    "expected": " Foobar {{ invalid ",
    "template": "{% raw %} Foobar {{ invalid {% endraw %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/raw_tag_test.rb",
    "line": 26,
    "expected": " Foobar invalid }} ",
    "template": "{% raw %} Foobar invalid }} {% endraw %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/raw_tag_test.rb",
    "line": 27,
    "expected": " Foobar {% invalid {% {% endraw ",
    "template": "{% raw %} Foobar {% invalid {% {% endraw {% endraw %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/raw_tag_test.rb",
    "line": 28,
    "expected": " Foobar {% {% {% ",
    "template": "{% raw %} Foobar {% {% {% {% endraw %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/raw_tag_test.rb",
    "line": 29,
    "expected": " test {% raw %} {% endraw %}",
    "template": "{% raw %} test {% raw %} {% {% endraw %}endraw %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/raw_tag_test.rb",
    "line": 31,
    "expected": " Foobar {% foo {% bar %}",
    "template": "{% raw %} Foobar {% foo {% bar %}{% endraw %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 9,
    "expected": "this text should come out of the template without change...",
    "template": "this text should come out of the template without change...",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 14,
    "expected": "blah",
    "template": "blah",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 15,
    "expected": "<blah>",
    "template": "<blah>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 16,
    "expected": "|,.:",
    "template": "|,.:",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 17,
    "expected": "",
    "template": "",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 21,
    "expected": "this shouldnt see any transformation either but has multiple lines\n              as you can clearly see here ...",
    "template": "this shouldnt see any transformation either but has multiple lines\n              as you can clearly see here ...",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 25,
    "expected": "the comment block should be removed  .. right?",
    "template": "the comment block should be removed {%comment%} be gone.. {%endcomment%} .. right?",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 30,
    "expected": "",
    "template": "{%comment%}{%endcomment%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 31,
    "expected": "",
    "template": "{%comment%}{% endcomment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 32,
    "expected": "",
    "template": "{% comment %}{%endcomment%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 33,
    "expected": "",
    "template": "{% comment %}{% endcomment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 34,
    "expected": "",
    "template": "{%comment%}comment{%endcomment%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 35,
    "expected": "",
    "template": "{% comment %}comment{% endcomment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 36,
    "expected": "",
    "template": "{% comment %} 1 {% comment %} 2 {% endcomment %} 3 {% endcomment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 38,
    "expected": "",
    "template": "{%comment%}{%blabla%}{%endcomment%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 39,
    "expected": "",
    "template": "{% comment %}{% blabla %}{% endcomment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 40,
    "expected": "",
    "template": "{%comment%}{% endif %}{%endcomment%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 41,
    "expected": "",
    "template": "{% comment %}{% endwhatever %}{% endcomment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 42,
    "expected": "",
    "template": "{% comment %}{% raw %} {{%%%%}}  }} { {% endcomment %} {% comment {% endraw %} {% endcomment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 43,
    "expected": "",
    "template": "{% comment %}{% \" %}{% endcomment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 44,
    "expected": "",
    "template": "{% comment %}{%%}{% endcomment %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 46,
    "expected": "foobar",
    "template": "foo{%comment%}comment{%endcomment%}bar",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 47,
    "expected": "foobar",
    "template": "foo{% comment %}comment{% endcomment %}bar",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 48,
    "expected": "foobar",
    "template": "foo{%comment%} comment {%endcomment%}bar",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 49,
    "expected": "foobar",
    "template": "foo{% comment %} comment {% endcomment %}bar",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 51,
    "expected": "foo  bar",
    "template": "foo {%comment%} {%endcomment%} bar",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 52,
    "expected": "foo  bar",
    "template": "foo {%comment%}comment{%endcomment%} bar",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 53,
    "expected": "foo  bar",
    "template": "foo {%comment%} comment {%endcomment%} bar",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 55,
    "expected": "foobar",
    "template": "foo{%comment%}\n                                     {%endcomment%}bar",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 61,
    "expected": "a-b:1 a-b:2",
    "template": "a-b:{{a-b}} {%assign a-b = 2 %}a-b:{{a-b}}",
    "assigns": {
      "a-b": "1"
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 71,
    "expected": "content foo content foo ",
    "template": "{{ var2 }}{% capture var2 %}{{ var }} foo {% endcapture %}{{ var2 }}{{ var2 }}",
    "assigns": {
      "var": "content"
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 90,
    "expected": " its 2 ",
    "template": "{% case condition %}{% when 1 %} its 1 {% when 2 %} its 2 {% endcase %}",
    "assigns": {
      "condition": 2
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 97,
    "expected": " its 1 ",
    "template": "{% case condition %}{% when 1 %} its 1 {% when 2 %} its 2 {% endcase %}",
    "assigns": {
      "condition": 1
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 104,
    "expected": "",
    "template": "{% case condition %}{% when 1 %} its 1 {% when 2 %} its 2 {% endcase %}",
    "assigns": {
      "condition": 3
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 111,
    "expected": " hit ",
    "template": "{% case condition %}{% when \"string here\" %} hit {% endcase %}",
    "assigns": {
      "condition": "string here"
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 118,
    "expected": "",
    "template": "{% case condition %}{% when \"string here\" %} hit {% endcase %}",
    "assigns": {
      "condition": "bad string here"
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 127,
    "expected": " hit ",
    "template": "{% case condition %}{% when 5 %} hit {% else %} else {% endcase %}",
    "assigns": {
      "condition": 5
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 134,
    "expected": " else ",
    "template": "{% case condition %}{% when 5 %} hit {% else %} else {% endcase %}",
    "assigns": {
      "condition": 6
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 141,
    "expected": " else ",
    "template": "{% case condition %} {% when 5 %} hit {% else %} else {% endcase %}",
    "assigns": {
      "condition": 6
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 149,
    "expected": "",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% endcase %}",
    "assigns": {
      "a": [

      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 150,
    "expected": "1",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% endcase %}",
    "assigns": {
      "a": [
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 151,
    "expected": "2",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% endcase %}",
    "assigns": {
      "a": [
        1,
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 152,
    "expected": "",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% endcase %}",
    "assigns": {
      "a": [
        1,
        1,
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 153,
    "expected": "",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% endcase %}",
    "assigns": {
      "a": [
        1,
        1,
        1,
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 154,
    "expected": "",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% endcase %}",
    "assigns": {
      "a": [
        1,
        1,
        1,
        1,
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 158,
    "expected": "else",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% else %}else{% endcase %}",
    "assigns": {
      "a": [

      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 164,
    "expected": "1",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% else %}else{% endcase %}",
    "assigns": {
      "a": [
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 170,
    "expected": "2",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% else %}else{% endcase %}",
    "assigns": {
      "a": [
        1,
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 176,
    "expected": "else",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% else %}else{% endcase %}",
    "assigns": {
      "a": [
        1,
        1,
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 182,
    "expected": "else",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% else %}else{% endcase %}",
    "assigns": {
      "a": [
        1,
        1,
        1,
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 188,
    "expected": "else",
    "template": "{% case a.size %}{% when 1 %}1{% when 2 %}2{% else %}else{% endcase %}",
    "assigns": {
      "a": [
        1,
        1,
        1,
        1,
        1
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 196,
    "expected": "else",
    "template": "{% case a.empty? %}{% when true %}true{% when false %}false{% else %}else{% endcase %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 202,
    "expected": "false",
    "template": "{% case false %}{% when true %}true{% when false %}false{% else %}else{% endcase %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 208,
    "expected": "true",
    "template": "{% case true %}{% when true %}true{% when false %}false{% else %}else{% endcase %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 214,
    "expected": "else",
    "template": "{% case NULL %}{% when true %}true{% when false %}false{% else %}else{% endcase %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 224,
    "expected": "menswear",
    "template": "{% case collection.handle %}{% when 'menswear-jackets' %}{% assign ptitle = 'menswear' %}{% when 'menswear-t-shirts' %}{% assign ptitle = 'menswear' %}{% else %}{% assign ptitle = 'womenswear' %}{% endcase %}{{ ptitle }}",
    "assigns": {
      "collection": {
        "handle": "menswear-jackets"
      }
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 225,
    "expected": "menswear",
    "template": "{% case collection.handle %}{% when 'menswear-jackets' %}{% assign ptitle = 'menswear' %}{% when 'menswear-t-shirts' %}{% assign ptitle = 'menswear' %}{% else %}{% assign ptitle = 'womenswear' %}{% endcase %}{{ ptitle }}",
    "assigns": {
      "collection": {
        "handle": "menswear-t-shirts"
      }
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 226,
    "expected": "womenswear",
    "template": "{% case collection.handle %}{% when 'menswear-jackets' %}{% assign ptitle = 'menswear' %}{% when 'menswear-t-shirts' %}{% assign ptitle = 'menswear' %}{% else %}{% assign ptitle = 'womenswear' %}{% endcase %}{{ ptitle }}",
    "assigns": {
      "collection": {
        "handle": "x"
      }
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 227,
    "expected": "womenswear",
    "template": "{% case collection.handle %}{% when 'menswear-jackets' %}{% assign ptitle = 'menswear' %}{% when 'menswear-t-shirts' %}{% assign ptitle = 'menswear' %}{% else %}{% assign ptitle = 'womenswear' %}{% endcase %}{{ ptitle }}",
    "assigns": {
      "collection": {
        "handle": "y"
      }
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 228,
    "expected": "womenswear",
    "template": "{% case collection.handle %}{% when 'menswear-jackets' %}{% assign ptitle = 'menswear' %}{% when 'menswear-t-shirts' %}{% assign ptitle = 'menswear' %}{% else %}{% assign ptitle = 'womenswear' %}{% endcase %}{{ ptitle }}",
    "assigns": {
      "collection": {
        "handle": "z"
      }
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 233,
    "expected": " its 1 or 2 or 3 ",
    "template": "{% case condition %}{% when 1 or 2 or 3 %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 1
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 234,
    "expected": " its 1 or 2 or 3 ",
    "template": "{% case condition %}{% when 1 or 2 or 3 %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 2
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 235,
    "expected": " its 1 or 2 or 3 ",
    "template": "{% case condition %}{% when 1 or 2 or 3 %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 3
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 236,
    "expected": " its 4 ",
    "template": "{% case condition %}{% when 1 or 2 or 3 %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 4
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 237,
    "expected": "",
    "template": "{% case condition %}{% when 1 or 2 or 3 %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 5
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 240,
    "expected": " its 1 or 2 or 3 ",
    "template": "{% case condition %}{% when 1 or \"string\" or null %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 1
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 241,
    "expected": " its 1 or 2 or 3 ",
    "template": "{% case condition %}{% when 1 or \"string\" or null %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": "string"
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 243,
    "expected": "",
    "template": "{% case condition %}{% when 1 or \"string\" or null %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": "something else"
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 248,
    "expected": " its 1 or 2 or 3 ",
    "template": "{% case condition %}{% when 1, 2, 3 %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 1
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 249,
    "expected": " its 1 or 2 or 3 ",
    "template": "{% case condition %}{% when 1, 2, 3 %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 2
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 250,
    "expected": " its 1 or 2 or 3 ",
    "template": "{% case condition %}{% when 1, 2, 3 %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 3
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 251,
    "expected": " its 4 ",
    "template": "{% case condition %}{% when 1, 2, 3 %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 4
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 252,
    "expected": "",
    "template": "{% case condition %}{% when 1, 2, 3 %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 5
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 255,
    "expected": " its 1 or 2 or 3 ",
    "template": "{% case condition %}{% when 1, \"string\", null %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": 1
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 256,
    "expected": " its 1 or 2 or 3 ",
    "template": "{% case condition %}{% when 1, \"string\", null %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": "string"
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 258,
    "expected": "",
    "template": "{% case condition %}{% when 1, \"string\", null %} its 1 or 2 or 3 {% when 4 %} its 4 {% endcase %}",
    "assigns": {
      "condition": "something else"
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 267,
    "expected": "variable",
    "template": "{% assign a = \"variable\"%}{{a}}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 272,
    "expected": "var2:  var2:content",
    "template": "var2:{{var2}} {%assign var2 = var%} var2:{{var2}}",
    "assigns": {
      "var": "content"
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 276,
    "expected": "",
    "template": "{% assign a = \"\"%}{{a}}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 280,
    "expected": "variable",
    "template": "{%for i in (1..2) %}{% assign a = \"variable\"%}{% endfor %}{{a}}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 289,
    "expected": "",
    "template": "{% case false %}{% huh %}true{% endcase %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 294,
    "expected": "one",
    "template": "{%cycle \"one\", \"two\"%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 295,
    "expected": "one two",
    "template": "{%cycle \"one\", \"two\"%} {%cycle \"one\", \"two\"%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 296,
    "expected": " two",
    "template": "{%cycle \"\", \"two\"%} {%cycle \"\", \"two\"%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 298,
    "expected": "one two one",
    "template": "{%cycle \"one\", \"two\"%} {%cycle \"one\", \"two\"%} {%cycle \"one\", \"two\"%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 307,
    "expected": "1 2 1 1 2 3 1",
    "template": "{%cycle 1,2%} {%cycle 1,2%} {%cycle 1,2%} {%cycle 1,2,3%} {%cycle 1,2,3%} {%cycle 1,2,3%} {%cycle 1,2,3%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 314,
    "expected": "one one two two one one",
    "template": "{%cycle 1: \"one\", \"two\" %} {%cycle 2: \"one\", \"two\" %} {%cycle 1: \"one\", \"two\" %} {%cycle 2: \"one\", \"two\" %} {%cycle 1: \"one\", \"two\" %} {%cycle 2: \"one\", \"two\" %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 322,
    "expected": "one one two two one one",
    "template": "{%cycle var1: \"one\", \"two\" %} {%cycle var2: \"one\", \"two\" %} {%cycle var1: \"one\", \"two\" %} {%cycle var2: \"one\", \"two\" %} {%cycle var1: \"one\", \"two\" %} {%cycle var2: \"one\", \"two\" %}",
    "assigns": {
      "var1": 1,
      "var2": 2
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 331,
    "expected": "array has 4 elements",
    "template": "array has {{ array.size }} elements",
    "assigns": {
      "array": [
        1,
        2,
        3,
        4
      ]
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 340,
    "expected": "",
    "template": "{% if true == empty %}?{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 341,
    "expected": "",
    "template": "{% if true == null %}?{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 342,
    "expected": "",
    "template": "{% if empty == true %}?{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 343,
    "expected": "",
    "template": "{% if null == true %}?{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/standard_tag_test.rb",
    "line": 355,
    "expected": "0 1 2 3",
    "template": "0{%\nfor i in (1..3)\n%} {{\ni\n}}{%\nendfor\n%}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 10,
    "expected": "  true  ",
    "template": " {% if true == true %} true {% else %} false {% endif %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 15,
    "expected": "  false  ",
    "template": " {% if true != true %} true {% else %} false {% endif %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 20,
    "expected": "  false  ",
    "template": " {% if 0 > 0 %} true {% else %} false {% endif %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 25,
    "expected": "  true  ",
    "template": " {% if 1 > 0 %} true {% else %} false {% endif %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 30,
    "expected": "  true  ",
    "template": " {% if 0 < 1 %} true {% else %} false {% endif %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 40,
    "expected": "  false  ",
    "template": " {% if null <= 0 %} true {% else %} false {% endif %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 53,
    "expected": "  true  ",
    "template": " {% if 'test' == 'test' %} true {% else %} false {% endif %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 58,
    "expected": "  false  ",
    "template": " {% if 'test' != 'test' %} true {% else %} false {% endif %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 63,
    "expected": "  true  ",
    "template": " {% if var == \"hello there!\" %} true {% else %} false {% endif %} ",
    "assigns": {
      "var": "hello there!"
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 68,
    "expected": "  true  ",
    "template": " {% if \"hello there!\" == var %} true {% else %} false {% endif %} ",
    "assigns": {
      "var": "hello there!"
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 73,
    "expected": "  true  ",
    "template": " {% if var == 'hello there!' %} true {% else %} false {% endif %} ",
    "assigns": {
      "var": "hello there!"
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 78,
    "expected": "  true  ",
    "template": " {% if 'hello there!' == var %} true {% else %} false {% endif %} ",
    "assigns": {
      "var": "hello there!"
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 95,
    "expected": "  false  ",
    "template": " {% if array == empty %} true {% else %} false {% endif %} ",
    "assigns": {
      "array": [
        1,
        2,
        3
      ]
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 108,
    "expected": "  true  ",
    "template": " {% if var != nil %} true {% else %} false {% endif %} ",
    "assigns": {
      "var": 1
    }
  },
  {
    "file": "test/integration/tags/statements_test.rb",
    "line": 111,
    "expected": "  true  ",
    "template": " {% if var != null %} true {% else %} false {% endif %} ",
    "assigns": {
      "var": 1
    }
  },
  {
    "file": "test/integration/tags/unless_else_tag_test.rb",
    "line": 9,
    "expected": "  ",
    "template": " {% unless true %} this text should not go into the output {% endunless %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/unless_else_tag_test.rb",
    "line": 10,
    "expected": "  this text should go into the output  ",
    "template": " {% unless false %} this text should go into the output {% endunless %} ",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/unless_else_tag_test.rb",
    "line": 14,
    "expected": "  you rock ?",
    "template": "{% unless true %} you suck {% endunless %} {% unless false %} you rock {% endunless %}?",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/unless_else_tag_test.rb",
    "line": 18,
    "expected": " YES ",
    "template": "{% unless true %} NO {% else %} YES {% endunless %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/unless_else_tag_test.rb",
    "line": 19,
    "expected": " YES ",
    "template": "{% unless false %} YES {% else %} NO {% endunless %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/unless_else_tag_test.rb",
    "line": 20,
    "expected": " YES ",
    "template": "{% unless \"foo\" %} NO {% else %} YES {% endunless %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/tags/unless_else_tag_test.rb",
    "line": 24,
    "expected": "23",
    "template": "{% for i in choices %}{% unless i %}{{ forloop.index }}{% endunless %}{% endfor %}",
    "assigns": {
      "choices": [
        1,
        null,
        false
      ]
    }
  },
  {
    "file": "test/integration/tags/unless_else_tag_test.rb",
    "line": 28,
    "expected": " TRUE  2  3 ",
    "template": "{% for i in choices %}{% unless i %} {{ forloop.index }} {% else %} TRUE {% endunless %}{% endfor %}",
    "assigns": {
      "choices": [
        1,
        null,
        false
      ]
    }
  },
  {
    "file": "test/integration/template_test.rb",
    "line": 404,
    "expected": "12345",
    "template": "{% assign nums = (x..y) %}{% for num in nums %}{{ num }}{% endfor %}",
    "assigns": {
      "x": 1,
      "y": 5
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 24,
    "expected": "      <div>\n        <p>\n          John\n        </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {{ 'John' }}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 44,
    "expected": "      <div>\n        <p>John</p>\n      </div>\n",
    "template": "      <div>\n        <p>\n\n\n          {{- 'John' -}}\n\n\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 66,
    "expected": "      <div>\n        <p>yes</p>\n      </div>\n",
    "template": "      <div>\n        <p>\n\n\n          {%- if true -%}\n          yes\n          {%- endif -%}\n\n\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 90,
    "expected": "      <div>\n        <p>\n          \n          yes\n          \n        </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {% if true %}\n          yes\n          {% endif %}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 108,
    "expected": "      <div>\n        <p>\n          \n        </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {% if false %}\n          no\n          {% endif %}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 115,
    "expected": "<p>John</p>",
    "template": "<p>{{- 'John' -}}</p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 122,
    "expected": "<p>yes</p>",
    "template": "<p>{%- if true -%}yes{%- endif -%}</p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 126,
    "expected": "<p></p>",
    "template": "<p>{%- if false -%}no{%- endif -%}</p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 132,
    "expected": "<p> yes </p>",
    "template": "<p> {%- if true %} yes {% endif -%} </p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 136,
    "expected": "<p></p>",
    "template": "<p> {%- if false %} no {% endif -%} </p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 142,
    "expected": "<p> yes </p>",
    "template": "<p> {% if true -%} yes {%- endif %} </p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 146,
    "expected": "<p>  </p>",
    "template": "<p> {% if false -%} no {%- endif %} </p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 152,
    "expected": "<p> yes </p>",
    "template": "<p> {% if true -%} yes {% endif -%} </p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 156,
    "expected": "<p> </p>",
    "template": "<p> {% if false -%} no {% endif -%} </p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 162,
    "expected": "<p> yes </p>",
    "template": "<p> {%- if true %} yes {%- endif %} </p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 166,
    "expected": "<p> </p>",
    "template": "<p> {%- if false %} no {%- endif %} </p>",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 183,
    "expected": "      <div>\n        <p>John\n        </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {{- 'John' }}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 203,
    "expected": "      <div>\n        <p>\n          yes\n        </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {%- if true %}\n          yes\n          {%- endif %}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 220,
    "expected": "      <div>\n        <p>\n        </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {%- if false %}\n          no\n          {%- endif %}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 237,
    "expected": "      <div>\n        <p>\n          John</p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {{ 'John' -}}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 257,
    "expected": "      <div>\n        <p>\n          yes\n          </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {% if true -%}\n          yes\n          {% endif -%}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 274,
    "expected": "      <div>\n        <p>\n          </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {% if false -%}\n          no\n          {% endif -%}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 294,
    "expected": "      <div>\n        <p>\n          yes\n          </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {%- if true %}\n          yes\n          {% endif -%}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 310,
    "expected": "      <div>\n        <p></p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {%- if false %}\n          no\n          {% endif -%}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 330,
    "expected": "      <div>\n        <p>\n          yes\n        </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {% if true -%}\n          yes\n          {%- endif %}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 349,
    "expected": "      <div>\n        <p>\n          \n        </p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {% if false -%}\n          no\n          {%- endif %}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 365,
    "expected": "      <div>\n        <p>John</p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {{- 'John' -}}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 383,
    "expected": "      <div>\n        <p>yes</p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {%- if true -%}\n          yes\n          {%- endif -%}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 399,
    "expected": "      <div>\n        <p></p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {%- if false -%}\n          no\n          {%- endif -%}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 416,
    "expected": "      <div>\n        <p>John,30</p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {{- 'John' -}},\n          {{- '30' -}}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 434,
    "expected": "      <div>\n        <p>yes</p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {%- if true -%}\n          yes\n          {%- endif -%}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 450,
    "expected": "      <div>\n        <p></p>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {%- if false -%}\n          no\n          {%- endif -%}\n        </p>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 480,
    "expected": "      <div>\n        <p>John30</p>\n        <b>\n          John30\n        </b>\n        <i>John\n          30</i>\n      </div>\n",
    "template": "      <div>\n        <p>\n          {{- 'John' -}}\n          {{- '30' -}}\n        </p>\n        <b>\n          {{ 'John' -}}\n          {{- '30' }}\n        </b>\n        <i>\n          {{- 'John' }}\n          {{ '30' -}}\n        </i>\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 498,
    "expected": "      <div><p>John</p></div>\n",
    "template": "      <div>\n        {%- if true -%}\n          {%- if true -%}\n            <p>\n              {{- 'John' -}}\n            </p>\n          {%- endif -%}\n        {%- endif -%}\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 502,
    "expected": "ab c",
    "template": "{{ \"a\" -}}{{ \"b\" }} c",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 529,
    "expected": "      <div>\n        \n          {%- if true -%}\n            <p>\n              {{- 'John' -}}\n            </p>\n          {%- endif -%}\n        \n      </div>\n",
    "template": "      <div>\n        {% raw %}\n          {%- if true -%}\n            <p>\n              {{- 'John' -}}\n            </p>\n          {%- endif -%}\n        {% endraw %}\n      </div>\n",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 533,
    "expected": "",
    "template": "\n{%- raw %}{% endraw %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 534,
    "expected": "",
    "template": "\n{%- if true %}{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/trim_mode_test.rb",
    "line": 535,
    "expected": "BC",
    "template": "{{ 'B' }} \n{%- if true %}C{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 10,
    "expected": "worked",
    "template": "{{test}}",
    "assigns": {
      "test": "worked"
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 11,
    "expected": "worked wonderfully",
    "template": "{{test}}",
    "assigns": {
      "test": "worked wonderfully"
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 52,
    "expected": "  worked  ",
    "template": "  {{ test }}  ",
    "assigns": {
      "test": "worked"
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 53,
    "expected": "  worked wonderfully  ",
    "template": "  {{ test }}  ",
    "assigns": {
      "test": "worked wonderfully"
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 62,
    "expected": "",
    "template": "{{ test }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 66,
    "expected": "",
    "template": "{% assign foo = blank %}{{ foo }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 70,
    "expected": "",
    "template": "{% assign foo = empty %}{{ foo }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 74,
    "expected": "worked",
    "template": "{{ test.test }}",
    "assigns": {
      "test": {
        "test": "worked"
      }
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 84,
    "expected": "",
    "template": "{{ nil }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 85,
    "expected": "cat",
    "template": "{{ nil | append: 'cat' }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 126,
    "expected": "worked",
    "template": "{{\ntest\n}}",
    "assigns": {
      "test": "worked"
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 130,
    "expected": "bar",
    "template": "{{ foo }}",
    "assigns": {
      "foo": "bar"
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 222,
    "expected": "helloworld",
    "template": "{{ \"hello\" | append: \"world\", }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 235,
    "expected": "hello12",
    "template": "{{ \"hello\" | append: \"1\", | append: \"2\", }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 248,
    "expected": "TEST",
    "template": "{{ \"test\" | upcase: }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 261,
    "expected": "TESTX",
    "template": "{{ \"test\" | append: \"x\" | upcase: }}",
    "assigns": {
    }
  },
  {
    "file": "test/integration/variable_test.rb",
    "line": 274,
    "expected": "TESTX",
    "template": "{{ \"test\" | append: \"x\", | upcase: }}",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/case_tag_unit_test.rb",
    "line": 45,
    "expected": "one",
    "template": "{%- case 1 -%}\n  {%- when 1 bar -%}\n    one\n  {%- else -%}\n    two\n{%- endcase -%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/case_tag_unit_test.rb",
    "line": 66,
    "expected": "one",
    "template": "{%- case 1 -%}\n  {%- when 2, 1 -%}\n    one\n  {%- else -%}\n    two\n{%- endcase -%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/case_tag_unit_test.rb",
    "line": 81,
    "expected": "one",
    "template": "{%- case 1 -%}\n  {%- when 2 or 1 -%}\n    one\n  {%- else -%}\n    two\n{%- endcase -%}\n",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/case_tag_unit_test.rb",
    "line": 96,
    "expected": "2 or empty",
    "template": "{%- case x -%}\n  {%- when 2 or empty -%}\n    2 or empty\n  {%- else -%}\n    not 2 or empty\n{%- endcase -%}\n",
    "assigns": {
      "x": 2
    }
  },
  {
    "file": "test/unit/tags/case_tag_unit_test.rb",
    "line": 99,
    "expected": "not 2 or empty",
    "template": "{%- case x -%}\n  {%- when 2 or empty -%}\n    2 or empty\n  {%- else -%}\n    not 2 or empty\n{%- endcase -%}\n",
    "assigns": {
      "x": {
        "a": "b"
      }
    }
  },
  {
    "file": "test/unit/tags/case_tag_unit_test.rb",
    "line": 100,
    "expected": "not 2 or empty",
    "template": "{%- case x -%}\n  {%- when 2 or empty -%}\n    2 or empty\n  {%- else -%}\n    not 2 or empty\n{%- endcase -%}\n",
    "assigns": {
      "x": [
        "a"
      ]
    }
  },
  {
    "file": "test/unit/tags/case_tag_unit_test.rb",
    "line": 101,
    "expected": "not 2 or empty",
    "template": "{%- case x -%}\n  {%- when 2 or empty -%}\n    2 or empty\n  {%- else -%}\n    not 2 or empty\n{%- endcase -%}\n",
    "assigns": {
      "x": 4
    }
  },
  {
    "file": "test/unit/tags/comment_tag_unit_test.rb",
    "line": 173,
    "expected": "",
    "template": "{% comment %}123{% endcomment xyz %}",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/comment_tag_unit_test.rb",
    "line": 174,
    "expected": "",
    "template": "{% comment %}123{% endcomment\txyz %}",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/comment_tag_unit_test.rb",
    "line": 175,
    "expected": "",
    "template": "{% comment %}123{% endcomment\nxyz %}",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/comment_tag_unit_test.rb",
    "line": 176,
    "expected": "",
    "template": "{% comment %}123{% endcomment\n   xyz  endcomment %}",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/comment_tag_unit_test.rb",
    "line": 177,
    "expected": "",
    "template": "{%comment}{% assign a = 1 %}{%endcomment}{% endif %}",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/comment_tag_unit_test.rb",
    "line": 181,
    "expected": "Hello!",
    "template": "      {%- comment -%}123{%- endcomment -%}Hello!",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/comment_tag_unit_test.rb",
    "line": 182,
    "expected": "Hello!",
    "template": "{%- comment -%}123{%- endcomment -%}     Hello!",
    "assigns": {
    }
  },
  {
    "file": "test/unit/tags/comment_tag_unit_test.rb",
    "line": 183,
    "expected": "Hello!",
    "template": "      {%- comment -%}123{%- endcomment -%}     Hello!",
    "assigns": {
    }
  }
]
