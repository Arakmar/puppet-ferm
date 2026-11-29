# frozen_string_literal: true

require 'spec_helper'

describe 'ferm::filename' do
  it { is_expected.to run.with_params('50', 'ssh').and_return('50-ssh.conf') }
  it { is_expected.to run.with_params(5, 'ssh').and_return('05-ssh.conf') }
  it { is_expected.to run.with_params('08', 'ssh').and_return('08-ssh.conf') }
  it { is_expected.to run.with_params('02', 'imap ssl').and_return('02-imap_ssl.conf') }
  it { is_expected.to run.with_params('50', 'borg_backup.example.org_/srv/repo').and_return('50-borg_backup.example.org__srv_repo.conf') }
  it { is_expected.to run.with_params('50', 'règles~').and_return('50-r_gles_.conf') }
  it { is_expected.to run.with_params('100', 'ssh').and_raise_error(ArgumentError) }
  it { is_expected.to run.with_params('50', '').and_raise_error(ArgumentError) }
end
