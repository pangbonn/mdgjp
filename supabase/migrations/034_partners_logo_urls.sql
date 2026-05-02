-- Migration 034: เพิ่ม logo_url ให้ partners
UPDATE partners SET logo_url = 'https://upload.wikimedia.org/wikipedia/commons/thumb/0/07/Tourism_Authority_of_Thailand_logo.svg/200px-Tourism_Authority_of_Thailand_logo.svg.png' WHERE abbr = 'TAT';
UPDATE partners SET logo_url = 'https://upload.wikimedia.org/wikipedia/commons/thumb/f/f1/AirAsia_New_Logo.svg/200px-AirAsia_New_Logo.svg.png'                               WHERE abbr = 'AA';
UPDATE partners SET logo_url = 'https://cdn6.agoda.net/images/kite-js/logo/agoda/color-default.svg'                                                                           WHERE abbr = 'AG';
