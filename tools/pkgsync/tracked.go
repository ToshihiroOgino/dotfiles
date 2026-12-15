package main

import (
	"bytes"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"slices"
	"sort"
	"strings"

	"go.yaml.in/yaml/v3"
)

// Tracked is packages/<mgr>.yaml. Repos are the extra package sources:
// buckets (scoop), taps (brew), PPAs (apt).
type Tracked struct {
	Repos    []string `yaml:"repos"`
	Packages []string `yaml:"packages"`
	Ignore   []string `yaml:"ignore"`
}

func trackedPath(root string, m Manager) string {
	return filepath.Join(root, "packages", m.Name()+".yaml")
}

func loadTracked(root string, m Manager) (Tracked, error) {
	var t Tracked
	b, err := os.ReadFile(trackedPath(root, m))
	if errors.Is(err, fs.ErrNotExist) {
		return t, nil
	}
	if err != nil {
		return t, err
	}
	dec := yaml.NewDecoder(bytes.NewReader(b))
	dec.KnownFields(true)
	if err := dec.Decode(&t); err != nil && err != io.EOF {
		return t, fmt.Errorf("%s: %w", trackedPath(root, m), err)
	}
	if err := dec.Decode(new(yaml.Node)); err != io.EOF {
		return t, fmt.Errorf("%s: unexpected data after the first document", trackedPath(root, m))
	}
	for _, xs := range [][]string{t.Repos, t.Packages, t.Ignore} {
		if slices.Contains(xs, "") {
			return t, fmt.Errorf(`%s: empty item (quote items that start with "!")`, trackedPath(root, m))
		}
	}
	return t, nil
}

func saveTracked(root string, m Manager, t Tracked) error {
	p := trackedPath(root, m)
	b, err := os.ReadFile(p)
	if err != nil && !errors.Is(err, fs.ErrNotExist) {
		return err
	}
	var doc yaml.Node
	if err := yaml.Unmarshal(b, &doc); err != nil {
		return fmt.Errorf("%s: %w", p, err)
	}
	var buf bytes.Buffer
	if len(doc.Content) == 0 {
		if len(b) > 0 {
			buf.Write(append(bytes.TrimRight(b, "\n"), '\n'))
		}
		doc.Kind = yaml.DocumentNode
		doc.Content = []*yaml.Node{{Kind: yaml.MappingNode}}
	}
	if top := doc.Content[0]; top.Kind != yaml.MappingNode {
		top.Kind, top.Tag, top.Value = yaml.MappingNode, "!!map", ""
	}
	setList(doc.Content[0], "repos", t.Repos)
	setList(doc.Content[0], "packages", t.Packages)
	setList(doc.Content[0], "ignore", t.Ignore)

	enc := yaml.NewEncoder(&buf)
	enc.SetIndent(2)
	if err := enc.Encode(&doc); err != nil {
		return err
	}
	if err := enc.Close(); err != nil {
		return err
	}
	if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
		return err
	}
	return writeFile(p, buf.Bytes())
}

func setList(mapping *yaml.Node, key string, values []string) {
	var name, list *yaml.Node
	for i := 0; i+1 < len(mapping.Content); i += 2 {
		if mapping.Content[i].Value == key {
			name, list = mapping.Content[i], mapping.Content[i+1]
		}
	}
	if list == nil {
		name, list = &yaml.Node{Kind: yaml.ScalarNode, Value: key}, &yaml.Node{}
		mapping.Content = append(mapping.Content, name, list)
	}
	listed := map[string]*yaml.Node{}
	for _, n := range list.Content {
		listed[n.Value] = n
	}
	var trailing []string
	for i, n := range list.Content {
		if n.FootComment != "" && (i == len(list.Content)-1 || !slices.Contains(values, n.Value)) {
			trailing = append(trailing, n.FootComment)
			n.FootComment = ""
		}
	}
	items := make([]*yaml.Node, len(values))
	for i, v := range values {
		if items[i] = listed[v]; items[i] == nil {
			items[i] = &yaml.Node{}
			items[i].SetString(v)
		}
	}
	if len(trailing) > 0 {
		last := name
		if len(items) > 0 {
			last = items[len(items)-1]
		}
		if last.FootComment != "" {
			trailing = append([]string{last.FootComment}, trailing...)
		}
		last.FootComment = strings.Join(trailing, "\n")
	}
	list.Kind, list.Tag, list.Value, list.Content = yaml.SequenceNode, "!!seq", "", items
	list.Style = 0
	if len(items) == 0 {
		list.Style = yaml.FlowStyle
	}
}

// Diff is the difference between this machine and the tracked list.
type Diff struct {
	AddPkgs, DelPkgs   []string
	AddRepos, DelRepos []string
}

func (d Diff) Empty() bool {
	return len(d.AddPkgs)+len(d.DelPkgs)+len(d.AddRepos)+len(d.DelRepos) == 0
}

// String is the plain form written to packages/pending/*.diff.
func (d Diff) String() string { return d.format(false) }

func (d Diff) format(p painter) string {
	var sb strings.Builder
	lines := func(sign, code, prefix string, xs []string) {
		for _, x := range xs {
			fmt.Fprintln(&sb, p.paint(code, sign+" "+prefix+x))
		}
	}
	lines("+", green, "repo:", d.AddRepos)
	lines("-", red, "repo:", d.DelRepos)
	lines("+", green, "", d.AddPkgs)
	lines("-", red, "", d.DelPkgs)
	return sb.String()
}

func compare(m Manager, t Tracked, s Snapshot) (Diff, error) {
	ign, err := parseIgnore(t.Ignore)
	if err != nil {
		return Diff{}, err
	}
	keep := func(xs []string) []string {
		var out []string
		for _, x := range xs {
			if !ign.Match(x) {
				out = append(out, x)
			}
		}
		return out
	}

	var d Diff
	cur, tr := keep(s.Packages), keep(t.Packages)
	// A tracked package that is installed from outside the repositories (a
	// local .deb, a URL manifest) is still installed: not a removal.
	// Likewise for packages the OS installer put there.
	present := append(append([]string{}, cur...), keep(s.External)...)
	present = append(present, keep(s.Initial)...)
	// Auto-installed packages are not reported as manual, but are present.
	present = append(present, keep(s.Installed)...)
	d.AddPkgs, d.DelPkgs = minus(cur, tr), minus(tr, present)
	curRepos, trRepos := keep(s.Repos), keep(t.Repos)
	d.AddRepos, d.DelRepos = minus(curRepos, trRepos), minus(trRepos, curRepos)
	return d, nil
}

// apply folds d into t: additions and removals.
func apply(t *Tracked, d Diff) {
	t.Packages = minus(merge(t.Packages, d.AddPkgs), d.DelPkgs)
	t.Repos = minus(merge(t.Repos, d.AddRepos), d.DelRepos)
}

// minus returns the sorted elements of a that are not in b.
func minus(a, b []string) []string {
	skip := make(map[string]bool, len(b))
	for _, x := range b {
		skip[x] = true
	}
	var out []string
	for _, x := range a {
		if !skip[x] {
			out = append(out, x)
		}
	}
	sort.Strings(out)
	return out
}

// merge returns the sorted union of a and b without duplicates.
func merge(a, b []string) []string {
	seen := map[string]bool{}
	out := []string{}
	for _, x := range append(append([]string{}, a...), b...) {
		if !seen[x] {
			seen[x] = true
			out = append(out, x)
		}
	}
	sort.Strings(out)
	return out
}
