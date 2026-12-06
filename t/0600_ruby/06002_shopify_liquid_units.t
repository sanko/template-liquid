use strict;
use warnings;
use lib qw[../../lib ../../blib/lib];
use Test::More;
use JSON::PP;
use Template::Liquid;

# Unit tests from Shopify's Liquid, the Ruby original, ported: its condition
# tests (assert_evaluates_true and _false, each run here as {% if %} with the
# two sides passed as data) and its tokenizer tests (compared without the
# empty strings this dist's tokenizer keeps), where this dist agrees with
# Ruby. From https://github.com/Shopify/liquid commit 15a2e32.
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
my $units = JSON::PP->new->utf8->decode(do { local $/; <DATA> });

# What the Ruby tests put in the context for a side naming a variable.
my %context = (array   => [1, 2, 3, 4, 5],
               one     => 'gnomeslab-and-or-liquid',
               another => 'gnomeslab-and-or-liquid'
);
for my $case (@{$units->{conditions}}) {
    my %assigns = %context;
    my @sides;
    for my $side (qw[left right]) {
        if (exists $case->{$side}{variable}) {
            push @sides, $case->{$side}{variable};
            next;
        }
        $assigns{$side} = $case->{$side}{value};
        push @sides, $side;
    }
    local $SIG{__WARN__} = sub { };
    my $out
        = Template::Liquid->parse(
        "{% if $sides[0] $case->{op} $sides[1] %}true{% else %}false{% endif %}"
        )->render(%assigns);
    is $out, ($case->{want} ? 'true' : 'false'),
        "$case->{file} line $case->{line}";
}
for my $case (@{$units->{tokens}}) {
    is_deeply [grep {length}
               Template::Liquid::Utility::tokenize($case->{source})],
        $case->{want}, "$case->{file} line $case->{line}";
}
done_testing;
__DATA__
{
  "conditions": [
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 18,
      "left": {
        "value": 1
      },
      "op": "==",
      "right": {
        "value": 1
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 19,
      "left": {
        "value": 1
      },
      "op": "!=",
      "right": {
        "value": 2
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 20,
      "left": {
        "value": 1
      },
      "op": "<>",
      "right": {
        "value": 2
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 21,
      "left": {
        "value": 1
      },
      "op": "<",
      "right": {
        "value": 2
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 22,
      "left": {
        "value": 2
      },
      "op": ">",
      "right": {
        "value": 1
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 24,
      "left": {
        "value": 2
      },
      "op": ">=",
      "right": {
        "value": 1
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 25,
      "left": {
        "value": 1
      },
      "op": "<=",
      "right": {
        "value": 2
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 28,
      "left": {
        "value": 1
      },
      "op": ">",
      "right": {
        "value": -1
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 29,
      "left": {
        "value": -1
      },
      "op": "<",
      "right": {
        "value": 1
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 30,
      "left": {
        "value": 1.0
      },
      "op": ">",
      "right": {
        "value": -1.0
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 31,
      "left": {
        "value": -1.0
      },
      "op": "<",
      "right": {
        "value": 1.0
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 35,
      "left": {
        "value": 1
      },
      "op": "==",
      "right": {
        "value": 2
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 36,
      "left": {
        "value": 1
      },
      "op": "!=",
      "right": {
        "value": 1
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 38,
      "left": {
        "value": 1
      },
      "op": "<",
      "right": {
        "value": 0
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 39,
      "left": {
        "value": 2
      },
      "op": ">",
      "right": {
        "value": 4
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 40,
      "left": {
        "value": 1
      },
      "op": ">=",
      "right": {
        "value": 3
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 41,
      "left": {
        "value": 2
      },
      "op": ">=",
      "right": {
        "value": 4
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 42,
      "left": {
        "value": 1
      },
      "op": "<=",
      "right": {
        "value": 0
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 43,
      "left": {
        "value": 1
      },
      "op": "<=",
      "right": {
        "value": 0
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 47,
      "left": {
        "value": "bob"
      },
      "op": "contains",
      "right": {
        "value": "o"
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 48,
      "left": {
        "value": "bob"
      },
      "op": "contains",
      "right": {
        "value": "b"
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 49,
      "left": {
        "value": "bob"
      },
      "op": "contains",
      "right": {
        "value": "bo"
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 50,
      "left": {
        "value": "bob"
      },
      "op": "contains",
      "right": {
        "value": "ob"
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 51,
      "left": {
        "value": "bob"
      },
      "op": "contains",
      "right": {
        "value": "bob"
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 53,
      "left": {
        "value": "bob"
      },
      "op": "contains",
      "right": {
        "value": "bob2"
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 54,
      "left": {
        "value": "bob"
      },
      "op": "contains",
      "right": {
        "value": "a"
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 55,
      "left": {
        "value": "bob"
      },
      "op": "contains",
      "right": {
        "value": "---"
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 87,
      "left": {
        "variable": "array"
      },
      "op": "contains",
      "right": {
        "value": 0
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 88,
      "left": {
        "variable": "array"
      },
      "op": "contains",
      "right": {
        "value": 1
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 89,
      "left": {
        "variable": "array"
      },
      "op": "contains",
      "right": {
        "value": 2
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 90,
      "left": {
        "variable": "array"
      },
      "op": "contains",
      "right": {
        "value": 3
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 91,
      "left": {
        "variable": "array"
      },
      "op": "contains",
      "right": {
        "value": 4
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 92,
      "left": {
        "variable": "array"
      },
      "op": "contains",
      "right": {
        "value": 5
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 93,
      "left": {
        "variable": "array"
      },
      "op": "contains",
      "right": {
        "value": 6
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 99,
      "left": {
        "variable": "not_assigned"
      },
      "op": "contains",
      "right": {
        "value": "0"
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 104,
      "left": {
        "value": 1
      },
      "op": "contains",
      "right": {
        "value": 0
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 108,
      "left": {
        "value": " 1 "
      },
      "op": "contains",
      "right": {
        "value": 1
      },
      "want": true
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 109,
      "left": {
        "value": " 1 "
      },
      "op": "contains",
      "right": {
        "value": 2
      },
      "want": false
    },
    {
      "file": "test/unit/condition_unit_test.rb",
      "line": 152,
      "left": {
        "variable": "one"
      },
      "op": "==",
      "right": {
        "variable": "another"
      },
      "want": true
    }
  ],
  "tokens": [
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 7,
      "source": " ",
      "want": [
        " "
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 8,
      "source": "hello world",
      "want": [
        "hello world"
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 9,
      "source": "{}",
      "want": [
        "{}"
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 13,
      "source": "{{funk}}",
      "want": [
        "{{funk}}"
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 14,
      "source": " {{funk}} ",
      "want": [
        " ",
        "{{funk}}",
        " "
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 15,
      "source": " {{funk}} {{so}} {{brother}} ",
      "want": [
        " ",
        "{{funk}}",
        " ",
        "{{so}}",
        " ",
        "{{brother}}",
        " "
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 16,
      "source": " {{  funk  }} ",
      "want": [
        " ",
        "{{  funk  }}",
        " "
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 20,
      "source": "{%comment%}",
      "want": [
        "{%comment%}"
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 21,
      "source": " {%comment%} ",
      "want": [
        " ",
        "{%comment%}",
        " "
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 23,
      "source": " {%comment%} {%endcomment%} ",
      "want": [
        " ",
        "{%comment%}",
        " ",
        "{%endcomment%}",
        " "
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 24,
      "source": "  {% comment %} {% endcomment %} ",
      "want": [
        "  ",
        "{% comment %}",
        " ",
        "{% endcomment %}",
        " "
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 35,
      "source": null,
      "want": [

      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 46,
      "source": "{{%%%}}",
      "want": [
        "{{%%%}}"
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 47,
      "source": "{%}}",
      "want": [
        "{%",
        "}}"
      ]
    },
    {
      "file": "test/unit/tokenizer_unit_test.rb",
      "line": 85,
      "source": "{% if true %}é{% endif %}",
      "want": [
        "{% if true %}",
        "é",
        "{% endif %}"
      ]
    }
  ]
}
