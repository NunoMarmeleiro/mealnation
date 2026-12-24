#!/usr/bin/env perl
# Fails when a protocol declared in a feature module has a throwing requirement that doesn't use
# typed throws of an error type declared in the same module (ADR-0018: SupabaseBackend turns known
# errors into the feature's Swift errors), or when a file in a feature's Domain folder imports
# anything but Foundation, Common or another feature (ADR-0020).
#
# Every protocol of a feature counts, whatever its name: SessionClient is as much a repository
# protocol as ProfileRepository. Every module is a feature unless listed in %shared.
#
# Perl, because the CI job for ios has no deno.
#
# Usage: scripts/check_feature_errors.pl <Sources directory of the Swift package>
use strict;
use warnings;
use File::Find;

my %shared = map { $_ => 1 } qw(Common APIClient SupabaseBackend);

my $sources = shift // die "usage: $0 <Sources directory>\n";
opendir my $dir, $sources or die "$sources: $!\n";
my @features = sort grep { !/^\./ && !$shared{$_} && -d "$sources/$_" } readdir $dir;
my %domain_may_import = map { $_ => 1 } qw(Foundation Common), @features;

# Replaces everything but newlines with spaces, so offsets and line numbers stay right.
sub blank { my $text = shift; $text =~ s/[^\n]/ /g; return $text }

# Swift source without the contents of comments and string literals.
sub code_of {
  my $path = shift;
  open my $file, '<', $path or die "$path: $!\n";
  my $code = do { local $/; <$file> } // '';
  $code =~ s{
      //[^\n]*
    | (?<comment> /\* (?: [^/*]++ | (?&comment) | /(?!\*) | \*(?!/) )*+ \*/ )
    | (?<hashes>\#*)""".*?"""\g{hashes}
    | (?<raw>\#+)"[^\n]*?"\g{raw}
    | "(?:\\.|[^"\\\n])*"
  }{blank($&)}gsex;
  return $code;
}

# The names of the error types a module declares, given all its code. The conformance may be in an
# extension, but the type itself must be the module's own.
sub error_types {
  my ($module, $code) = @_;
  my $kind = qr/\b(?:enum|struct|class|actor)\s+/;
  my %declared = map { $_ => 1 } $code =~ /$kind(\w+)/g;
  my @names;
  while ($code =~ /(?:$kind|\bextension\s+(?:\Q$module\E\s*\.\s*)?)(\w+)\s*:([^{]*)\{/g) {
    my ($name, $conformances) = ($1, $2);
    next unless $declared{$name};
    push @names, $name if grep { /^\s*(?:\S+\s+)*(?:Swift\.)?(?:Error|LocalizedError)\s*$/ } split /,/, $conformances;
  }
  return @names;
}

# The requirements in a protocol body, as [name, offset, thrown], for those that throw; thrown is
# '' when untyped.
sub throwing_requirements {
  my $body = shift;
  # A closure parameter may throw what it likes, so only the text outside brackets counts.
  $body =~ s/(\[(?:[^\[\]]++|(?1))*+\])/blank($1)/ge;
  $body =~ s/(\bthrows\s*)?(\((?:[^()]++|(?2))*+\))/defined $1 ? $& : blank($2)/ge;

  my @found;
  my $keyword = qr/(?<![\w`.])(?:func|init|var|subscript|associatedtype|typealias)(?![\w`])/;
  while ($body =~ /($keyword)(.*?)(?=$keyword|\z)/gs) {
    my ($kind, $rest, $offset) = ($1, $2, $-[0]);
    next if $kind eq 'associatedtype' || $kind eq 'typealias';
    my $name = $kind;
    $name = $1 if $kind =~ /func|var/ && $rest =~ /^\s*(`?\w+`?|[^\s\w(]+)/;
    # Accessors state effects in braces; a function states them before its return type.
    my $effects = $kind =~ /var|subscript/ ? ($rest =~ /(\{.*\})/s ? $1 : '') : $rest =~ s/->.*//sr;
    next unless $effects =~ /\bthrows\b\s*(?:\(\s*(.*?)\s*\))?/s;
    push @found, [$name, $offset, $1 // ''];
  }
  return @found;
}

my ($protocols, $bad) = (0, 0);
for my $feature (@features) {
  my %code;
  find({ no_chdir => 1, wanted => sub { $code{$_} = code_of($_) if /\.swift$/ && -f } }, "$sources/$feature");
  my %own = map { $_ => 1, "$feature.$_" => 1 } error_types($feature, join "\n", values %code);

  for my $path (sort keys %code) {
    if ($path =~ m{^\Q$sources/$feature\E/Domain/}) {
      while ($code{$path} =~ /^[^\S\n]*(?:@\w+\s+|(?:public|package|internal|fileprivate|private)\s+)*import\s+(?:(?:struct|class|enum|protocol|typealias|func|let|var)\s+)?(\w+)/gm) {
        my ($module, $end) = ($1, $+[0]);
        next if $domain_may_import{$module};
        my $line = 1 + (substr($code{$path}, 0, $end) =~ tr/\n//);
        print "$path:$line: a Domain folder may not import $module (ADR-0020)\n";
        $bad = 1;
      }
    }
    while ($code{$path} =~ /\bprotocol\s+(\w+)[^{}]*(\{(?:[^{}]++|(?2))*+\})/g) {
      my ($protocol, $body, $start) = ($1, $2, $-[2]);
      $protocols++;
      for my $requirement (throwing_requirements($body)) {
        my ($name, $offset, $thrown) = @$requirement;
        next if $own{$thrown};
        my $line = 1 + (substr($code{$path}, 0, $start + $offset) =~ tr/\n//);
        my $problem = $thrown eq '' ? 'untyped throws' : "throws($thrown)";
        print "$path:$line: $protocol.$name has $problem; use throws(...) with an error type declared in $feature (ADR-0018)\n";
        $bad = 1;
      }
    }
  }
}

# Finding nothing means the modules moved, not that they are right.
die "no protocol found in a feature module under $sources\n" unless $protocols;
exit $bad;
