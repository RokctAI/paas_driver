// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, version 3.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.


// Bundled Afrikaans (af) UI strings for the translation keys this SDK uses.
// Keys are BACKEND translation keys (the values TrKeys constants hold).
// Served backend rows always win; this map is the offline/unseeded fallback
// consulted by base_sdk's BundledTranslations before the humanized key.
const Map<String, String> kAuthAfTranslations = {
  'auth_or': 'OF',
  'auth_continue_with_google': 'Gaan voort met Google',
  'auth_continue_with_facebook': 'Gaan voort met Facebook',
  'auth_continue_with_apple': 'Gaan voort met Apple',
  'auth_continue_with_email': 'Gaan voort met e-pos',
  'auth_create_an_account': 'Skep \'n rekening',
  'auth_continue_accepts_terms': 'Deur voort te gaan aanvaar jy die Bepalings en Privaatheidsbeleid',
  'auth_continue_terms_lead': 'Deur voort te gaan aanvaar jy die',
  'auth_two_factor_tag': 'Twee-faktor',
  'auth_two_factor_title': 'Tik jou kode in',
  'auth_two_factor_sub': 'Tik die 6-syfer-kode uit jou verifikasie-app in.',
  'auth_two_factor_first_sub': 'Voeg hierdie rekening eers by jou verifikasie-app, ook as daar reeds \'n ouer inskrywing is. Tik dan die 6-syfer-kode van die nuwe inskrywing in.',
  'auth_two_factor_add_app': 'Voeg by my verifikasie-app',
  'auth_two_factor_copied': 'Opstel-skakel gekopieer. Plak dit in jou verifikasie-app.',
  'auth_two_factor_sign_in': 'Meld aan',
  'auth_two_factor_wrong_code': 'Daardie kode het nie gewerk nie. Probeer die nuutste een.',
  'auth_two_factor_wrong_first_code': "Daardie kode het nie gewerk nie. 'n Ouer inskrywing tel nie meer nie: tik op Voeg by my verifikasie-app, en tik dan die kode van die nuwe inskrywing in.",
  'auth_code_sent_to': "Ons het 'n 6-syfer-kode gestuur na",
  'auth_code_late': "Nog nie daar nie? Dit kan 'n paar minute neem. Kyk ook in jou gemorspos.",
  'auth_code_sent_again': "Ons het 'n nuwe kode gestuur. Enige een van die twee werk.",
  'auth_reset_title': "Kies 'n nuwe wagwoord",
  'auth_reset_sub': "Tik jou e-pos in en ons stuur vir jou 'n 6-syfer-kode.",
  'auth_reset_send': "Stuur vir my 'n kode",
  'auth_reset_back': 'Terug na aanmelding',
  'auth_reset_code_title': 'Kyk in jou e-pos',
  'auth_reset_code_sub': "As daardie e-pos 'n rekening het, is 'n 6-syfer-kode op pad. Dit werk een keer, vir 10 minute.",
  'auth_reset_code_label': '6-syfer-kode',
  'auth_reset_new_password': 'Nuwe wagwoord',
  'auth_reset_new_password_hint': 'Minstens 8 karakters.',
  'auth_reset_save': 'Stoor nuwe wagwoord',
  'auth_reset_send_again': "Stuur 'n nuwe kode",
  'auth_reset_other_email': "Gebruik 'n ander e-pos",
  'auth_reset_sent_again': "Ons het 'n nuwe kode gestuur. Net die nuutste een werk.",
  'auth_reset_done_title': 'Jou nuwe wagwoord is gestoor',
  'auth_reset_done_sub': 'Jy is oral anders afgemeld. Meld aan met jou nuwe wagwoord.',
  'auth_reset_problem_email': "Dit lyk nie soos 'n e-posadres nie.",
  'auth_reset_problem_code': "Daardie kode het nie gewerk nie. Kyk weer, of stuur 'n nuwe een.",
  'auth_reset_problem_short': 'Jou nuwe wagwoord moet minstens 8 karakters hê.',
  'auth_reset_problem_wait': "Te veel probeerslae. Wag 'n paar minute en probeer dan weer.",
  'auth_reset_problem_later': "Iets het aan ons kant verkeerd geloop. Probeer weer oor 'n minuut.",
  'reset_password_either_text': 'Tik die e-posadres of foonnommer van jou rekening in, en ons stuur vir jou \'n kode om jou wagwoord terug te stel.',
  'reset_password_phone_text': 'Tik die foonnommer van jou rekening in, en ons stuur vir jou \'n kode om jou wagwoord terug te stel.',
};
