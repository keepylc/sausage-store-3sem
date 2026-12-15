package test

import (
	"net"
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// Tests read the state prepared by CI and never apply or destroy infrastructure.
func terraformOptions() *terraform.Options {
	return &terraform.Options{
		TerraformDir: "..",
		NoColor:      true,
	}
}

func TestVmAvalability(t *testing.T) {
	opts := terraformOptions()

	devName := terraform.Output(t, opts, "vm_dev_name")
	prodName := terraform.Output(t, opts, "vm_prod_name")
	devExternalIP := terraform.Output(t, opts, "vm_dev_external_ip")
	prodExternalIP := terraform.Output(t, opts, "vm_prod_external_ip")
	devInternalIP := terraform.Output(t, opts, "vm_dev_internal_ip")
	prodInternalIP := terraform.Output(t, opts, "vm_prod_internal_ip")

	assert.Equal(t, "vm-dev", devName)
	assert.Equal(t, "vm-prod", prodName)

	externalIPs := []struct {
		name string
		ip   string
	}{
		{name: "vm_dev_external_ip", ip: devExternalIP},
		{name: "vm_prod_external_ip", ip: prodExternalIP},
	}
	for _, item := range externalIPs {
		require.NotEmpty(t, item.ip, "%s must not be empty", item.name)
		assert.NotNil(t, net.ParseIP(item.ip), "%s must be a valid IP, got %q", item.name, item.ip)
	}

	internalIPs := []struct {
		name string
		ip   string
	}{
		{name: "vm_dev_internal_ip", ip: devInternalIP},
		{name: "vm_prod_internal_ip", ip: prodInternalIP},
	}
	for _, item := range internalIPs {
		assert.NotEmpty(t, item.ip, "%s must not be empty", item.name)
	}
}
