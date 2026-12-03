package spec_test

import (
	"path/filepath"
	"runtime"

	. "github.com/genesis-community/testkit/v2/testing"
	. "github.com/onsi/ginkgo/v2"
	. "github.com/onsi/gomega"
)

var _ = BeforeSuite(func() {
	_, filename, _, _ := runtime.Caller(0)
	KitDir, _ = filepath.Abs(filepath.Join(filepath.Dir(filename), "../"))
})

var _ = Describe("Blacksmith Kit", func() {
	Describe("default stemcell", func() {
		Test(Environment{
			Name:        "noble",
			CloudConfig: "aws",
			CPI:         "aws",
		})
	})

	Describe("resolute", func() {
		Test(Environment{
			Name:        "resolute",
			CloudConfig: "aws",
			CPI:         "aws",
		})
		Test(Environment{
			Name:        "resolute-certificates",
			CloudConfig: "aws",
			CPI:         "aws",
		})
		Test(Environment{
			Name:        "resolute-commands",
			CloudConfig: "aws",
			CPI:         "aws",
		})
		Test(Environment{
			Name:        "resolute-ocf",
			CloudConfig: "aws",
			Exodus:      "ocf",
			CPI:         "aws",
		})
		Test(Environment{
			Name:        "resoluteagent",
			CloudConfig: "aws",
			Exodus:      "agent",
			CPI:         "aws",
		})
		Test(Environment{
			Name:        "resolutevalkey",
			CloudConfig: "aws",
			CPI:         "aws",
		})
		Test(Environment{
			Name:        "resolute-wrong-stemcell-os",
			CloudConfig: "aws",
			CPI:         "aws",
			OutputMatchers: OutputMatchers{
				GenesisAddSecrets: ContainSubstring("stemcell os to"),
				GenesisCheck:      ContainSubstring("stemcell os to"),
				GenesisManifest:   ContainSubstring("stemcell os to"),
			},
		})
		Test(Environment{
			Name:        "resolute-stemcell-without-feature",
			CloudConfig: "aws",
			CPI:         "aws",
			OutputMatchers: OutputMatchers{
				GenesisAddSecrets: ContainSubstring("Enable the feature and remove that parameter"),
				GenesisCheck:      ContainSubstring("Enable the feature and remove that parameter"),
				GenesisManifest:   ContainSubstring("Enable the feature and remove that parameter"),
			},
		})
	})

	Describe("pxc forge", func() {
		Test(Environment{
			Name:        "pxc",
			CloudConfig: "aws",
			CPI:         "aws",
		})
		Test(Environment{
			Name:        "resolutepxc",
			CloudConfig: "aws",
			CPI:         "aws",
		})
	})

	Describe("patroni forge", func() {
		Test(Environment{
			Name:        "patroni",
			CloudConfig: "aws",
			CPI:         "aws",
		})
		Test(Environment{
			Name:        "resolutepatroni",
			CloudConfig: "aws",
			CPI:         "aws",
		})
		Test(Environment{
			Name:        "patronibackup",
			CloudConfig: "aws",
			CPI:         "aws",
		})
	})
})
